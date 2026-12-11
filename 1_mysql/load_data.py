import csv, os
import mysql.connector
from dotenv import load_dotenv

load_dotenv()   # reads the .env file

TABLE = os.environ["TABLE_NAME"]
csv_path = os.path.join(os.path.dirname(__file__), "..", "data", "amazon.csv")

# 1. Read the CSV (empty cells become NULL)
with open(csv_path, newline="", encoding="utf-8-sig") as f:
    reader = csv.reader(f)
    header = next(reader)
    rows = [[v if v != "" else None for v in row] for row in reader]
print(f"Read {len(rows)} rows from the CSV")

# 2. Connect to MySQL (host, user, password, database)
conn = mysql.connector.connect(
    host=os.environ["DB_HOST"],
    user=os.environ["DB_USER"],
    password=os.environ["DB_PASS"],
    database=os.environ["DB_NAME"],
)
cur = conn.cursor()

# 3. Empty the table first, so running the script twice never doubles the rows
cur.execute(f"TRUNCATE TABLE {TABLE}")

# 4. Insert all rows; %s are safe placeholders for the values
placeholders = ", ".join(["%s"] * len(header))
sql = f"INSERT INTO {TABLE} ({', '.join(header)}) VALUES ({placeholders})"
cur.executemany(sql, rows)
conn.commit()

cur.execute(f"SELECT COUNT(*) FROM {TABLE}")
print("Rows now in the table:", cur.fetchone()[0])
cur.close()
conn.close()