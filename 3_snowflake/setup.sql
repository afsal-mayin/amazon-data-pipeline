-- Phase 3: Snowflake setup for the Amazon pipeline
-- Run each statement one at a time.

USE ROLE ACCOUNTADMIN;

-- 1. Database and schemas (RAW = untouched data, CLEAN = cleaned data)
CREATE DATABASE AMAZON_LOCAL_DB;
CREATE SCHEMA AMAZON_LOCAL_DB.RAW;
CREATE SCHEMA AMAZON_LOCAL_DB.CLEAN;

-- 2. Storage integration: a trusted link to the S3 bucket through an AWS role
CREATE STORAGE INTEGRATION s3_local_int
  TYPE = EXTERNAL_STAGE
  STORAGE_PROVIDER = 'S3'
  ENABLED = TRUE
  STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::<YOUR_ACCOUNT_ID>:role/snowflake-local-role'
  STORAGE_ALLOWED_LOCATIONS = ('s3://afsal-amazon-local-2026/amazon_products/');

-- Copy STORAGE_AWS_IAM_USER_ARN and STORAGE_AWS_EXTERNAL_ID from this output
-- into the trust policy of the AWS role.
DESC INTEGRATION s3_local_int;

-- 3. File format and stage (a pointer to the S3 folder)
CREATE OR REPLACE FILE FORMAT AMAZON_LOCAL_DB.RAW.amazon_csv_fmt
  TYPE = CSV
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'
  SKIP_HEADER = 1;

CREATE OR REPLACE STAGE AMAZON_LOCAL_DB.RAW.amazon_local_stage
  URL = 's3://afsal-amazon-local-2026/amazon_products/'
  STORAGE_INTEGRATION = s3_local_int
  FILE_FORMAT = AMAZON_LOCAL_DB.RAW.amazon_csv_fmt;

LIST @AMAZON_LOCAL_DB.RAW.amazon_local_stage;

-- 4. Raw table: every column is text, exactly as it arrives
CREATE OR REPLACE TABLE AMAZON_LOCAL_DB.RAW.RAW_AMAZON_SALES (
  product_id STRING, product_name STRING, category STRING,
  discounted_price STRING, actual_price STRING, discount_percentage STRING,
  rating STRING, rating_count STRING, about_product STRING,
  user_id STRING, user_name STRING, review_id STRING,
  review_title STRING, review_content STRING,
  img_link STRING, product_link STRING,
  snapshot_month STRING,
  loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- 5. Snowpipe: loads each new CSV from S3 automatically
CREATE OR REPLACE PIPE AMAZON_LOCAL_DB.RAW.amazon_local_pipe AUTO_INGEST = TRUE AS
COPY INTO AMAZON_LOCAL_DB.RAW.RAW_AMAZON_SALES
  (product_id, product_name, category, discounted_price, actual_price,
   discount_percentage, rating, rating_count, about_product, user_id,
   user_name, review_id, review_title, review_content, img_link,
   product_link, snapshot_month)
FROM @AMAZON_LOCAL_DB.RAW.amazon_local_stage
PATTERN = '.*[.]csv';

-- The notification_channel value goes into the S3 event notification.
SHOW PIPES IN SCHEMA AMAZON_LOCAL_DB.RAW;

-- Checks
SELECT SYSTEM$PIPE_STATUS('AMAZON_LOCAL_DB.RAW.amazon_local_pipe');
SELECT COUNT(*) FROM AMAZON_LOCAL_DB.RAW.RAW_AMAZON_SALES;