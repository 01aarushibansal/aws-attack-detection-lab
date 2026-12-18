"""Ground truth: every API call Stratus Red Team made (its user agent contains 'stratus-red-team')."""
import duckdb
con = duckdb.connect("cloudtrail.duckdb", read_only=True)
print(con.execute("""
    SELECT eventName, count(*) AS calls, min(eventTime) AS first_seen
    FROM ct WHERE userAgent ILIKE '%stratus-red-team%'
    GROUP BY eventName ORDER BY first_seen
""").df().to_markdown(index=False))
