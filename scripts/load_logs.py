"""Load CloudTrail .json.gz files from logs/ into a DuckDB table called ct."""
import glob, gzip, json
import duckdb, pandas as pd

rows = []
for path in glob.glob("logs/**/*.json.gz", recursive=True):
    with gzip.open(path, "rt") as f:
        for r in json.load(f).get("Records", []):
            who = r.get("userIdentity") or {}
            rows.append({
                "eventTime": r.get("eventTime"),
                "eventSource": r.get("eventSource"),
                "eventName": r.get("eventName"),
                "userArn": who.get("arn"),
                "callerUserName": who.get("userName"),
                "sourceIP": r.get("sourceIPAddress"),
                "userAgent": r.get("userAgent"),
                "errorCode": r.get("errorCode"),
                "recipientAccountId": r.get("recipientAccountId"),
                "requestParameters": json.dumps(r.get("requestParameters")),
            })

df = pd.DataFrame(rows)
df["eventTime"] = pd.to_datetime(df["eventTime"], utc=True).dt.tz_localize(None)  # UTC
con = duckdb.connect("cloudtrail.duckdb")
con.execute("CREATE OR REPLACE TABLE ct AS SELECT * FROM df")
print(f"Loaded {len(df)} events from {df['eventTime'].min()} to {df['eventTime'].max()}")
