SET NAMES utf8mb4;

CREATE DATABASE IF NOT EXISTS chatbi_demo
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;

USE chatbi_demo;

DROP TABLE IF EXISTS ads_city_operation_daily;
DROP TABLE IF EXISTS dws_network_quality_daily;
DROP TABLE IF EXISTS dws_complaint_daily;
DROP TABLE IF EXISTS dws_user_monthly;
DROP TABLE IF EXISTS dim_community;
DROP TABLE IF EXISTS dim_product;
DROP TABLE IF EXISTS dim_city;

CREATE TABLE dim_city (
  city_id INT PRIMARY KEY,
  city_name VARCHAR(50) NOT NULL UNIQUE,
  province_name VARCHAR(50) NOT NULL
);

CREATE TABLE dim_product (
  product_id INT PRIMARY KEY,
  product_name VARCHAR(50) NOT NULL UNIQUE,
  product_type VARCHAR(50) NOT NULL
);

CREATE TABLE dim_community (
  community_id INT PRIMARY KEY,
  community_name VARCHAR(100) NOT NULL,
  city_id INT NOT NULL,
  city_name VARCHAR(50) NOT NULL,
  FOREIGN KEY (city_id) REFERENCES dim_city(city_id)
);

CREATE TABLE dws_user_monthly (
  stat_month DATE NOT NULL,
  city_id INT NOT NULL,
  city_name VARCHAR(50) NOT NULL,
  product_id INT NOT NULL,
  product_name VARCHAR(50) NOT NULL,
  active_user_cnt INT NOT NULL,
  churn_user_cnt INT NOT NULL,
  new_user_cnt INT NOT NULL,
  revenue_amount DECIMAL(14,2) NOT NULL,
  PRIMARY KEY (stat_month, city_id, product_id),
  INDEX idx_user_month_city (stat_month, city_name),
  FOREIGN KEY (city_id) REFERENCES dim_city(city_id),
  FOREIGN KEY (product_id) REFERENCES dim_product(product_id)
);

CREATE TABLE dws_complaint_daily (
  stat_date DATE NOT NULL,
  city_id INT NOT NULL,
  city_name VARCHAR(50) NOT NULL,
  community_id INT NOT NULL,
  community_name VARCHAR(100) NOT NULL,
  product_id INT NOT NULL,
  product_name VARCHAR(50) NOT NULL,
  complaint_type VARCHAR(50) NOT NULL,
  complaint_cnt INT NOT NULL,
  valid_complaint_cnt INT NOT NULL,
  PRIMARY KEY (stat_date, city_id, community_id, product_id, complaint_type),
  INDEX idx_complaint_date_city (stat_date, city_name),
  INDEX idx_complaint_type (complaint_type),
  FOREIGN KEY (city_id) REFERENCES dim_city(city_id),
  FOREIGN KEY (community_id) REFERENCES dim_community(community_id),
  FOREIGN KEY (product_id) REFERENCES dim_product(product_id)
);

CREATE TABLE dws_network_quality_daily (
  stat_date DATE NOT NULL,
  city_id INT NOT NULL,
  city_name VARCHAR(50) NOT NULL,
  community_id INT NOT NULL,
  community_name VARCHAR(100) NOT NULL,
  product_id INT NOT NULL,
  product_name VARCHAR(50) NOT NULL,
  offline_alarm_cnt INT NOT NULL,
  poor_quality_user_cnt INT NOT NULL,
  total_user_cnt INT NOT NULL,
  avg_latency_ms DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (stat_date, city_id, community_id, product_id),
  INDEX idx_quality_date_city (stat_date, city_name),
  FOREIGN KEY (city_id) REFERENCES dim_city(city_id),
  FOREIGN KEY (community_id) REFERENCES dim_community(community_id),
  FOREIGN KEY (product_id) REFERENCES dim_product(product_id)
);

CREATE TABLE ads_city_operation_daily (
  stat_date DATE NOT NULL,
  city_id INT NOT NULL,
  city_name VARCHAR(50) NOT NULL,
  broadband_active_user_cnt INT NOT NULL,
  broadband_churn_user_cnt INT NOT NULL,
  complaint_cnt INT NOT NULL,
  poor_quality_user_cnt INT NOT NULL,
  total_user_cnt INT NOT NULL,
  broadband_revenue_amount DECIMAL(14,2) NOT NULL,
  PRIMARY KEY (stat_date, city_id),
  INDEX idx_ads_date_city (stat_date, city_name),
  FOREIGN KEY (city_id) REFERENCES dim_city(city_id)
);
