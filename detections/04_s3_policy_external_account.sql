-- T1537: bucket policy grants access to an AWS account that is not ours
SELECT eventTime, userArn,
       json_extract_string(requestParameters, '$.bucketName') AS bucket,
       array_to_string(list_filter(regexp_extract_all(requestParameters, 'arn:aws:iam::(\d{12})', 1),
                   lambda x: x != recipientAccountId), ', ') AS external_accounts
FROM ct
WHERE eventName = 'PutBucketPolicy'
  AND len(list_filter(regexp_extract_all(requestParameters, 'arn:aws:iam::(\d{12})', 1),
                      lambda x: x != recipientAccountId)) > 0;
