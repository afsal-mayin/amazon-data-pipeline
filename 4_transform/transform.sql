-- Phase 4: clean the raw data and calculate KPIs

-- 1. Clean table: numbers instead of text, one row per product per month
CREATE OR REPLACE TABLE AMAZON_LOCAL_DB.CLEAN.AMAZON_SALES_CLEAN AS
SELECT
  product_id,
  product_name,
  SPLIT_PART(category, '|', 1)                                                AS main_category,
  category                                                                    AS category_path,
  TRY_TO_DECIMAL(REPLACE(REPLACE(discounted_price, '₹', ''), ',', ''), 12, 2) AS discounted_price,
  TRY_TO_DECIMAL(REPLACE(REPLACE(actual_price, '₹', ''), ',', ''), 12, 2)     AS actual_price,
  TRY_TO_DECIMAL(REPLACE(discount_percentage, '%', ''), 5, 1)                 AS discount_pct,
  TRY_TO_DECIMAL(rating, 3, 1)                                                AS rating,
  TRY_TO_NUMBER(REPLACE(rating_count, ',', ''))                               AS rating_count,
  snapshot_month
FROM AMAZON_LOCAL_DB.RAW.RAW_AMAZON_SALES
QUALIFY ROW_NUMBER() OVER (PARTITION BY product_id, snapshot_month ORDER BY loaded_at) = 1;

-- 2. KPI 1: products and average rating per main category
SELECT main_category, COUNT(*) AS products, ROUND(AVG(rating), 2) AS avg_rating
FROM AMAZON_LOCAL_DB.CLEAN.AMAZON_SALES_CLEAN
GROUP BY main_category ORDER BY products DESC;

-- 3. KPI 2: average discount per main category
SELECT main_category, ROUND(AVG(discount_pct), 1) AS avg_discount_pct
FROM AMAZON_LOCAL_DB.CLEAN.AMAZON_SALES_CLEAN
GROUP BY main_category ORDER BY avg_discount_pct DESC;

-- 4. KPI 3: top 10 most reviewed products
SELECT product_name, rating_count, rating
FROM AMAZON_LOCAL_DB.CLEAN.AMAZON_SALES_CLEAN
ORDER BY rating_count DESC NULLS LAST LIMIT 10;

-- 5. KPI 4: discount band against average rating
SELECT CASE WHEN discount_pct < 25 THEN '1. under 25%'
            WHEN discount_pct < 50 THEN '2. 25-49%'
            ELSE '3. 50% and above' END AS discount_band,
       COUNT(*) AS products, ROUND(AVG(rating), 2) AS avg_rating
FROM AMAZON_LOCAL_DB.CLEAN.AMAZON_SALES_CLEAN
GROUP BY discount_band ORDER BY discount_band;