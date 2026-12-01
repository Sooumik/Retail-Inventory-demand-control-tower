-- RETAIL INVENTORY & DEMAND CONTROL TOWER
-- Combined setup + direct CSV import (no Table Data Import Wizard)
-- MySQL 8.0+ / MySQL Workbench
--
-- Before running:
-- 1) Put sales_sql_export.csv and inventory_sql_export.csv in C:/retail_sql_import/
-- 2) Enable OPT_LOCAL_INFILE=1 in the Workbench connection Advanced > Others setting,
--    then disconnect and reconnect. The server-side option is enabled below.
-- 3) This script clears both target tables before reloading them. It replaces their current contents.

-- Stage 2 / Part 1
-- Run this file in MySQL Workbench BEFORE importing the two CSV exports.
-- Target DB: MySQL 8.0+

CREATE DATABASE IF NOT EXISTS retail_control_tower
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE retail_control_tower;

-- One row per sales record exported from sales_clean in the Python notebook.
CREATE TABLE IF NOT EXISTS sales_clean (
    sales_row_id           BIGINT NOT NULL,
    transaction_date      DATE NULL,
    supplier              VARCHAR(120) NULL,
    product_no            VARCHAR(80) NULL,
    product_description   VARCHAR(255) NULL,
    product_category      VARCHAR(120) NULL,
    store                 VARCHAR(80) NULL,
    channel               VARCHAR(80) NULL,
    qty_sold              DECIMAL(18,3) NULL,
    sales_amount          DECIMAL(18,2) NULL,
    cogs                  DECIMAL(18,2) NULL,
    is_return             TINYINT NULL,
    positive_units_sold   DECIMAL(18,3) NULL,
    gross_profit          DECIMAL(18,2) NULL,
    return_flag           TINYINT NULL,
    PRIMARY KEY (sales_row_id),
    INDEX idx_sales_date (transaction_date),
    INDEX idx_sales_product_store (product_no, store),
    INDEX idx_sales_supplier (supplier),
    INDEX idx_sales_store (store)
) ENGINE=InnoDB;

-- One current inventory position per Store x Product No, prepared in Python.
-- Negative and zero stock/cost exceptions are retained for investigation.
CREATE TABLE IF NOT EXISTS inventory_current (
    inventory_row_id       BIGINT NOT NULL,
    start_date             DATE NULL,
    supplier               VARCHAR(120) NULL,
    product_no             VARCHAR(80) NULL,
    product_description    VARCHAR(255) NULL,
    product_category       VARCHAR(120) NULL,
    store                  VARCHAR(80) NULL,
    channel                VARCHAR(80) NULL,
    qty_on_hand            DECIMAL(18,3) NULL,
    cost_of_stocks         DECIMAL(18,2) NULL,
    stock_unit_cost_price  DECIMAL(18,4) NULL,
    positive_cost_value    DECIMAL(18,2) NULL,
    PRIMARY KEY (inventory_row_id),
    INDEX idx_inventory_product_store (product_no, store),
    INDEX idx_inventory_supplier (supplier),
    INDEX idx_inventory_store (store)
) ENGINE=InnoDB;

-- Load both cleaned CSV exports directly, bypassing the import wizard.

USE retail_control_tower;

-- Enable local CSV loading on the MySQL server. Requires suitable admin privileges.
SET GLOBAL local_infile = 1;

-- Confirm server-side local loading is ON (result should be 1).
SELECT @@GLOBAL.local_infile AS local_infile_enabled;

-- Clear any previous/partial import so rerunning does not duplicate records.
TRUNCATE TABLE sales_clean;
TRUNCATE TABLE inventory_current;

-- Load sales export: 15 fields, in the same order as sales_sql_export.csv.
LOAD DATA LOCAL INFILE 'C:/Users/SAMSUNG/OneDrive/Desktop/Retail_Sales_Inventory_Analytics/Cleaned_Data/sales_sql_export.csv'
INTO TABLE sales_clean
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
    sales_row_id,
    transaction_date,
    supplier,
    product_no,
    product_description,
    product_category,
    store,
    channel,
    qty_sold,
    sales_amount,
    cogs,
    is_return,
    positive_units_sold,
    gross_profit,
    return_flag
);

-- Load inventory export: 12 fields, in the same order as inventory_sql_export.csv.
LOAD DATA LOCAL INFILE 'C:/Users/SAMSUNG/OneDrive/Desktop/Retail_Sales_Inventory_Analytics/Cleaned_Data/inventory_sql_export.csv'
INTO TABLE inventory_current
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
    inventory_row_id,
    start_date,
    supplier,
    product_no,
    product_description,
    product_category,
    store,
    channel,
    qty_on_hand,
    cost_of_stocks,
    stock_unit_cost_price,
    positive_cost_value
);

-- Verify imported row counts. Expected: 125751 and 22701.
SELECT 'sales_clean' AS table_name, COUNT(*) AS imported_rows
FROM sales_clean
UNION ALL
SELECT 'inventory_current' AS table_name, COUNT(*) AS imported_rows
FROM inventory_current;
