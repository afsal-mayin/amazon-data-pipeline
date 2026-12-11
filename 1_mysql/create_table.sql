CREATE DATABASE IF NOT EXISTS amazon_sales_project;
USE amazon_sales_project;

CREATE TABLE amazon_sales (
    product_id VARCHAR(50),
    product_name TEXT,
    category TEXT,
    discounted_price VARCHAR(50),
    actual_price VARCHAR(50),
    discount_percentage VARCHAR(20),
    rating VARCHAR(20),
    rating_count VARCHAR(50),
    about_product TEXT,
    user_id TEXT,
    user_name TEXT,
    review_id TEXT,
    review_title TEXT,
    review_content LONGTEXT,
    img_link TEXT,
    product_link TEXT
);