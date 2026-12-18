# AWS Attack & Detection Lab

![AWS Attack & Detection Lab](docs/screenshots/00_cover.png)

I attacked my own AWS account with 8 real cloud attack techniques using [Stratus Red Team](https://stratus-red-team.cloud/), recorded everything with AWS CloudTrail, and wrote SQL detections to catch each attack.

**Result: 8 of 8 attacks detected**, plus a ground-truth comparison that shows which attacker steps my rules did *not* cover.

---

## How it works

```mermaid
flowchart LR
    A[Stratus Red Team<br/>on my Mac] -- "attacks using a<br/>'stolen' access key" --> B[AWS account<br/>us-east-2]
    B -- every API call --> C[CloudTrail<br/>lab-trail]
    C -- log files --> D[S3 bucket]
    D -- aws s3 sync --> E[Python + DuckDB<br/>on my Mac]
    E --> F[8 SQL detection rules]
    F --> G[Results:<br/>detected / missed]
```

1. **Attack:** Stratus Red Team acts as an attacker who has stolen an AWS access key ("assume breach"). Each technique sets up a target, attacks it in 1–2 seconds, then cleans up.
2. **Record:** a multi-region CloudTrail trail records every management API call into an S3 bucket.
3. **Detect:** the logs are downloaded and loaded into DuckDB, and 8 SQL rules search them for attacker behavior.
4. **Validate:** results are compared with ground truth: every API call Stratus actually made.

## Results

| # | Attack (Stratus technique) | MITRE ATT&CK | Detected | Detection rule |
|---|---|---|---|---|
| 1 | Stop CloudTrail logging (`aws.defense-evasion.cloudtrail-stop`) | T1562.008 | ✅ | `01_cloudtrail_tampering.sql` |
| 2 | Retrieve EC2 password data, 30 calls (`aws.credential-access.ec2-get-password-data`) | T1552 | ✅ | `02_ec2_password_data_bruteforce.sql` |
| 3 | Dump 20 Secrets Manager secrets (`aws.credential-access.secretsmanager-retrieve-secrets`) | T1555.006 | ✅ | `03_secrets_mass_retrieval.sql` |
| 4 | Backdoor S3 bucket policy to an external account (`aws.exfiltration.s3-backdoor-bucket-policy`) | T1537 | ✅ | `04_s3_policy_external_account.sql` |
| 5 | Share EBS snapshot with an external account (`aws.exfiltration.ec2-share-ebs-snapshot`) | T1537 | ✅ | `05_ebs_snapshot_shared.sql` |
| 6 | Create an admin IAM user (`aws.persistence.iam-create-admin-user`) | T1136.003 | ✅ | `06_iam_admin_policy_attached.sql` |
| 7 | Create access key on another user (`aws.persistence.iam-backdoor-user`) | T1098.001 | ✅ | `07_access_key_for_other_user.sql` |
| 8 | Lambda resource policy open to `*` (`aws.persistence.lambda-backdoor-function`) | Persistence (TA0003) | ✅ | `08_lambda_external_invoke.sql` |

![Detection results](docs/screenshots/06_detections_8_of_8.png)

**Notes**
- **Noise:** rule 01 also flagged 2 `DeleteTrail` calls from Stratus's cleanup. That's expected, because deleting a trail is suspicious too.
- **Bonus catch:** rule 07 also flagged the access key that attack 6 created for its new admin user.
- **Harmless events correctly ignored:** 2 of 3 `PutBucketPolicy` calls were normal policies letting CloudTrail write to a bucket, and rule 04 did not flag them. Rule 05 flagged the snapshot *share* but not the *unshare*.

## Ground truth: what my rules missed

Every Stratus API call carries a `stratus-red-team` user agent, so I listed all of them (`scripts/stratus_events.py`): ~60 event types and 400+ calls. Most are setup and cleanup. The impact actions were all detected, but these attacker steps had **no rule**:

| Missed step | API calls | Why it matters |
|---|---|---|
| Identity check | `GetCallerIdentity` | Usually an attacker's first call. Here it came from Stratus's own tooling, but no rule would catch it |
| Secret discovery | `ListSecrets` | Reconnaissance right before the secret dump |
| Role setup | `CreateRole` → `PutRolePolicy` → `AssumeRole` | Stratus's setup for attack 2. A new role created and assumed straight away is worth an alert |
| Plain user creation | `CreateUser` | Only flagged when admin rights are attached |

Also, two `DeleteTrail` cleanup calls did *not* carry the Stratus user agent. That's a reminder that user agents are unreliable for detection, because attackers control them.

![Ground truth](docs/screenshots/07_ground_truth_stratus_events.png)

## Findings about the AWS environment

- **Region lock:** this Free-plan account (AWS's new account experience) only allows **us-east-2**. Creating the trail in us-east-1 failed with an *explicit deny in a service control policy (SCP)*.
- **Guardrail blocked cleanup:** attack 7 succeeded, but Stratus's cleanup failed because an SCP denies `iam:DeleteLoginProfile`. The test user remains, with **0 permissions and no access keys**. This shows SCPs apply even to an `AdministratorAccess` user: preventive controls sit above IAM permissions.
- **IAM events are logged in us-east-1** (IAM is a global service), so a multi-region trail was needed to capture attacks 6 and 7.

![Leftover user after SCP block](docs/screenshots/10_iam_users_leftover_after_scp_block.jpg)

## Limitations

- I wrote these rules **knowing what the attacks would do**, so 8/8 is a best case. The harder test is running them over normal activity to measure false positives.
- Each Stratus technique runs on its own; a real intrusion chains steps together.
- Only management events were logged (data events such as S3 object reads were off).
- Fixed hourly windows can be gamed: a burst split across the top of the hour can stay under a threshold. Sliding windows would be sturdier.

## Run it yourself

**Requirements:** AWS account, AWS CLI, Python 3, [Stratus Red Team](https://stratus-red-team.cloud/user-guide/getting-started/)

```bash
# 1. Point at your lab account and region
export AWS_PROFILE=lab AWS_REGION=us-east-2

# 2. Create a multi-region CloudTrail trail (console: CloudTrail → Create trail)

# 3. Run an attack
stratus detonate aws.defense-evasion.cloudtrail-stop --cleanup

# 4. Wait ~15 minutes, then download the logs
aws s3 sync s3://<your-trail-bucket>/AWSLogs/ logs/

# 5. Load and detect
pip install -r requirements.txt
python3 scripts/load_logs.py
python3 scripts/run_detections.py
python3 scripts/stratus_events.py   # ground truth
```

⚠️ Use a dedicated lab account, never one with real workloads.

## Repository structure

```
detections/          8 SQL detection rules (one per attack)
scripts/
  load_logs.py       Loads CloudTrail .json.gz files into DuckDB
  run_detections.py  Runs every rule and prints the hits
  stratus_events.py  Ground truth: all calls made by Stratus
results/             Attack timeline and results
docs/screenshots/    Screenshots (account ID, IP and key IDs masked)
```

Raw CloudTrail logs are excluded via `.gitignore` because they contain account details.

## What I'd do next

- Add rules for the gaps: reconnaissance (`GetCallerIdentity`, `ListSecrets` → many `GetSecretValue`) and a role created and assumed straight away
- Run the rules over a week of normal activity to measure false positives
- Convert the rules to Sigma so they work in any SIEM

## Write-up

Medium article: *coming soon*

## Tools

AWS CloudTrail · Amazon S3 · AWS IAM · Stratus Red Team · Terraform (via Stratus) · Python · DuckDB · SQL · MITRE ATT&CK
