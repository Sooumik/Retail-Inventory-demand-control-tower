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

-- After running this file:
-- 1) Right-click retail_control_tower.sales_clean > Table Data Import Wizard.
-- 2) Import sales_sql_export.csv and map columns by matching names.
-- 3) Repeat for inventory_current using inventory_sql_export.csv.
-- 4) Then run 02_retail_analysis_and_powerbi_views.sql.
