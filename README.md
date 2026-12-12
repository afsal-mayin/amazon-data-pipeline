# Amazon Data Pipeline

An end-to-end data pipeline: Amazon product data goes from MySQL to S3, into Snowflake, gets cleaned, and the results go back to S3 (one folder per month) and into a Streamlit dashboard.

## Architecture

```
amazon.csv -> MySQL (local) -> Python export -> S3 amazon_products/YYYY-MM/
   -> Snowpipe -> Snowflake RAW -> SQL cleaning -> Snowflake CLEAN
   -> COPY INTO -> S3 clean/YYYY-MM/   (cleaned data + KPI files)
   -> Streamlit dashboard
```

| Stage | Tool | Purpose |
| --- | --- | --- |
| Source | MySQL | Holds the Kaggle Amazon dataset (1465 rows, 16 columns) |
| Extract | Python, mysql-connector-python, boto3 | Reads the table and uploads a monthly CSV to S3 |
| Raw landing | AWS S3 `amazon_products/` | One untouched CSV per month |
| Load | Snowflake storage integration, stage, Snowpipe | Loads each new file automatically |
| Transform | Snowflake SQL | Converts text to numbers and removes repeated products |
| Output | Snowflake `COPY INTO` to S3 `clean/` | Saves the cleaned data and four KPI files per month |
| Report | Streamlit | Dashboard with the KPIs |

## Project structure

```
1_mysql/          table definition and CSV loader
2_local_export/   MySQL to S3 export script (and a batch file to run it)
3_snowflake/      integration, stage, raw table, Snowpipe
4_transform/      cleaning SQL, KPI queries, unload to S3
5_dashboard/      Streamlit app
```

## S3 layout

```
amazon_products/2026-12/amazon_products_2026-12.csv      raw data from MySQL
clean/2026-12/amazon_sales_clean_2026-12.csv             cleaned data
clean/2026-12/kpi_category_2026-12.csv                   products and rating per category
clean/2026-12/kpi_discount_2026-12.csv                   average discount per category
clean/2026-12/kpi_discount_band_2026-12.csv              discount band against rating
clean/2026-12/kpi_top_products_2026-12.csv               top 10 most reviewed products
```

## How to run

1. Install packages: `pip install -r requirements.txt`
2. Create a `.env` file (never commit it) with: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_DEFAULT_REGION`, `DB_HOST`, `DB_USER`, `DB_PASS`, `DB_NAME`, `TABLE_NAME`, `BUCKET`
3. Create the MySQL table with `1_mysql/create_table.sql`, then load the data: `python 1_mysql/load_data.py`
4. Export to S3: `python 2_local_export/export_to_s3.py`
5. Run `3_snowflake/setup.sql` in Snowflake, then `4_transform/transform.sql`, then `4_transform/unload_to_s3.sql`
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
- The IAM user can only upload to one bucket. Snowflake reaches S3 through a storage integration and an IAM role with separate read and write policies, so no keys are stored in Snowflake.