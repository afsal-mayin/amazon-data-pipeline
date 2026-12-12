-- Phase 6: write the cleaned data and the KPI results back to S3, one folder per month
-- Change the month in the file paths (2026-12) for each run.

USE ROLE ACCOUNTADMIN;

-- Allow Snowflake to write to the clean/ folder (the AWS role also needs the write policy)
ALTER STORAGE INTEGRATION s3_local_int SET STORAGE_ALLOWED_LOCATIONS = (
  's3://afsal-amazon-local-2026/amazon_products/',
  's3://afsal-amazon-local-2026/clean/'
);

CREATE OR REPLACE STAGE AMAZON_LOCAL_DB.CLEAN.clean_stage
  URL = 's3://afsal-amazon-local-2026/clean/'
  STORAGE_INTEGRATION = s3_local_int;

-- Cleaned table
COPY INTO @AMAZON_LOCAL_DB.CLEAN.clean_stage/2026-12/amazon_sales_clean_2026-12.csv
FROM (SELECT * FROM AMAZON_LOCAL_DB.CLEAN.AMAZON_SALES_CLEAN)
FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = NONE)
HEADER = TRUE SINGLE = TRUE OVERWRITE = TRUE;

-- KPI 1: products and rating per category
COPY INTO @AMAZON_LOCAL_DB.CLEAN.clean_stage/2026-12/kpi_category_2026-12.csv
FROM (
  SELECT main_category, COUNT(*) AS products, ROUND(AVG(rating), 2) AS avg_rating
  FROM AMAZON_LOCAL_DB.CLEAN.AMAZON_SALES_CLEAN
  GROUP BY main_category ORDER BY products DESC
)
FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = NONE)
HEADER = TRUE SINGLE = TRUE OVERWRITE = TRUE;

-- KPI 2: average discount per category
COPY INTO @AMAZON_LOCAL_DB.CLEAN.clean_stage/2026-12/kpi_discount_2026-12.csv
FROM (
  SELECT main_category, ROUND(AVG(discount_pct), 1) AS avg_discount_pct
  FROM AMAZON_LOCAL_DB.CLEAN.AMAZON_SALES_CLEAN
  GROUP BY main_category ORDER BY avg_discount_pct DESC
)
FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = NONE)
HEADER = TRUE SINGLE = TRUE OVERWRITE = TRUE;

-- KPI 3: top 10 most reviewed products
COPY INTO @AMAZON_LOCAL_DB.CLEAN.clean_stage/2026-12/kpi_top_products_2026-12.csv
FROM (
  SELECT product_name, rating_count, rating
  FROM AMAZON_LOCAL_DB.CLEAN.AMAZON_SALES_CLEAN
  ORDER BY rating_count DESC NULLS LAST LIMIT 10
)
FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = NONE)
HEADER = TRUE SINGLE = TRUE OVERWRITE = TRUE;

-- KPI 4: discount band against rating
COPY INTO @AMAZON_LOCAL_DB.CLEAN.clean_stage/2026-12/kpi_discount_band_2026-12.csv
FROM (
  SELECT CASE WHEN discount_pct < 25 THEN '1. under 25%'
              WHEN discount_pct < 50 THEN '2. 25-49%'
              ELSE '3. 50% and above' END AS discount_band,
         COUNT(*) AS products, ROUND(AVG(rating), 2) AS avg_rating
  FROM AMAZON_LOCAL_DB.CLEAN.AMAZON_SALES_CLEAN
  GROUP BY discount_band ORDER BY discount_band
)
FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = NONE)
HEADER = TRUE SINGLE = TRUE OVERWRITE = TRUE;