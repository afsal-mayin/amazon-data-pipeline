# Amazon Data Pipeline

An end-to-end data pipeline that moves Amazon product data from MySQL to a Streamlit dashboard through AWS S3 and Snowflake.

## Architecture

```
amazon.csv -> MySQL (local) -> Python export script -> AWS S3 -> Snowpipe -> Snowflake RAW -> SQL cleaning -> Snowflake CLEAN -> Streamlit dashboard
```

| Stage | Tool | Purpose |
| --- | --- | --- |
| Source | MySQL | Holds the Kaggle Amazon dataset (1465 rows, 16 columns) |
| Extract | Python, mysql-connector-python, boto3 | Reads the table and uploads a monthly CSV to S3 |
| Landing | AWS S3 | Stores one CSV per month under `amazon_products/YYYY-MM/` |
| Load | Snowflake storage integration, stage, Snowpipe | Loads each new file automatically |
| Transform | Snowflake SQL | Cleans text into numbers and removes repeated products |
| Report | Streamlit | Dashboard with KPIs |

## Project structure

```
1_mysql/          table definition and CSV loader
2_local_export/   MySQL to S3 export script
3_snowflake/      integration, stage, raw table, Snowpipe
4_transform/      cleaning SQL and KPI queries
5_dashboard/      Streamlit app
```

## How to run

1. Install packages: `pip install -r requirements.txt`
2. Create a `.env` file (never commit it) with: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_DEFAULT_REGION`, `DB_HOST`, `DB_USER`, `DB_PASS`, `DB_NAME`, `TABLE_NAME`, `BUCKET`
3. Create the MySQL table with `1_mysql/create_table.sql`, then load the data: `python 1_mysql/load_data.py`
4. Export to S3: `python 2_local_export/export_to_s3.py`
5. Run `3_snowflake/setup.sql` in Snowflake, then `4_transform/transform.sql`
6. Copy `5_dashboard/.streamlit/secrets.toml.example` to `secrets.toml`, fill in your login, then `cd 5_dashboard` and `streamlit run app.py`

## Data cleaning rules

- Prices (for example ₹1,099) and discounts (64%) were text, so the symbols were removed and the values converted to numbers.
- One product had a rating that was not a number; it became an empty value.
- 114 repeated rows were removed, keeping one row per product (1351 products).
- The main category is the first part of the category path.

## Findings

- Electronics, Home&Kitchen and Computers&Accessories hold about 97% of the products.
- 49% of products are discounted by 50% or more.
- Higher discounts go with slightly lower average ratings (4.17 under 25% discount, 4.06 at 50% or more). The difference is small and does not prove cause.

## Security notes

- Passwords and keys live only in `.env` and `secrets.toml`, which are git-ignored.
- The IAM user can only upload to one bucket. Snowflake reads S3 through a storage integration and an IAM role, with no stored keys.