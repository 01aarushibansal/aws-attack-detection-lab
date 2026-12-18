"""Run every detections/*.sql file against the ct table and print the hits."""
import glob, os
import duckdb

con = duckdb.connect("cloudtrail.duckdb", read_only=True)
for path in sorted(glob.glob("detections/*.sql")):
    name = os.path.basename(path)
    hits = con.execute(open(path).read()).df()
    print(f"\n=== {name}: {'DETECTED, ' + str(len(hits)) + ' hit(s)' if len(hits) else 'no hits'}")
    if len(hits):
        print(hits.head(10).to_markdown(index=False))
