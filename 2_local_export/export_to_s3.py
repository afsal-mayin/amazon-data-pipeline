import csv, io, os
from datetime import datetime, timezone

import boto3
import mysql.connector
from dotenv import load_dotenv

load_dotenv()  # reads the .env file and loads its values

TABLE = os.environ["TABLE_NAME"]
month = datetime.now(timezone.utc).strftime("%Y-%m")

# 1. Connect to MySQL and read the table
conn = mysql.connector.connect(
    host=os.environ["DB_HOST"],
    user=os.environ["DB_USER"],
    password=os.environ["DB_PASS"],
    database=os.environ["DB_NAME"],
)
cur = conn.cursor()
cur.execute(f"SELECT * FROM {TABLE}")
header = [col[0] for col in cur.description]
rows = cur.fetchall()
cur.close()
conn.close()
print(f"Read {len(rows)} rows from MySQL")

# 2. Build the CSV in memory, adding the snapshot_month column
buffer = io.StringIO()
writer = csv.writer(buffer)
writer.writerow(header + ["snapshot_month"])
for row in rows:
    writer.writerow([("" if v is None else v) for v in row] + [month])

# 3. Upload to S3 (boto3 finds the keys in the environment variables)
key = f"amazon_products/{month}/amazon_products_{month}.csv"
s3 = boto3.client("s3")
s3.put_object(
    Bucket=os.environ["BUCKET"],
    Key=key,
    Body=buffer.getvalue().encode("utf-8"),
    ContentType="text/csv",
)
print(f"Uploaded to s3://{os.environ['BUCKET']}/{key}")