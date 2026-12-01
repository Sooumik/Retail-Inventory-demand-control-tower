-- Stage 2 / Part 2
-- Run this file AFTER importing sales_sql_export.csv and inventory_sql_export.csv.
-- Target DB: MySQL 8.0+

USE retail_control_tower;

/* ============================================================
   A. DATA-QUALITY CHECKS
   ============================================================ */

-- A1. Confirm imported row counts.
SELECT 'sales_clean' AS table_name, COUNT(*) AS row_count FROM sales_clean
UNION ALL
SELECT 'inventory_current', COUNT(*) FROM inventory_current;

-- A2. Check missing key fields in sales.
SELECT
    SUM(transaction_date IS NULL) AS missing_transaction_date,
    SUM(product_no IS NULL OR TRIM(product_no) = '') AS missing_product_no,
    SUM(store IS NULL OR TRIM(store) = '') AS missing_store,
    SUM(sales_amount IS NULL) AS missing_sales_amount
FROM sales_clean;

-- A3. Check missing key fields in current inventory.
SELECT
    SUM(product_no IS NULL OR TRIM(product_no) = '') AS missing_product_no,
    SUM(store IS NULL OR TRIM(store) = '') AS missing_store,
    SUM(qty_on_hand IS NULL) AS missing_qty_on_hand,
    SUM(cost_of_stocks IS NULL) AS missing_cost_of_stocks
FROM inventory_current;

-- A4. Check duplicate current inventory keys. Expected: zero rows.
SELECT store, product_no, COUNT(*) AS duplicate_count
FROM inventory_current
GROUP BY store, product_no
HAVING COUNT(*) > 1
ORDER BY duplicate_count DESC;

-- A5. Inventory quantity and cost exceptions. Do not delete these rows.
SELECT
    COUNT(*) AS negative_cost_records,
    SUM(qty_on_hand < 0) AS negative_quantity_records,
    SUM(qty_on_hand = 0) AS zero_quantity_records,
    SUM(qty_on_hand > 0) AS positive_quantity_records,
    ROUND(SUM(CASE WHEN cost_of_stocks < 0 THEN cost_of_stocks ELSE 0 END), 2)
        AS total_negative_cost_value
FROM inventory_current
WHERE cost_of_stocks < 0;

-- A6. Reconcile inventory cost against quantity x unit cost.
-- Investigate rows where the rounded difference is greater than 0.01.
SELECT
    store, product_no, supplier, qty_on_hand, cost_of_stocks,
    stock_unit_cost_price,
    ROUND(qty_on_hand * stock_unit_cost_price, 2) AS expected_cost,
    ROUND(cost_of_stocks - (qty_on_hand * stock_unit_cost_price), 2) AS cost_difference
FROM inventory_current
WHERE ABS(ROUND(cost_of_stocks - (qty_on_hand * stock_unit_cost_price), 2)) > 0.01
ORDER BY ABS(cost_difference) DESC
LIMIT 100;

-- A7. Check sales date range and core measures.
SELECT
    MIN(transaction_date) AS first_sales_date,
    MAX(transaction_date) AS last_sales_date,
    SUM(sales_amount) AS total_sales_amount,
    SUM(gross_profit) AS total_gross_profit,
    SUM(positive_units_sold) AS total_positive_units_sold,
    SUM(return_flag) AS return_rows,
    COUNT(*) AS sales_rows
FROM sales_clean;

/* ============================================================
   B. REUSABLE ANALYTICAL VIEWS
   ============================================================ */

-- B1. Product ABC classification, matching the Python 80% / 95% rule.
CREATE OR REPLACE VIEW vw_powerbi_abc AS
WITH product_sales AS (
    SELECT
        product_no,
        product_description,
        product_category,
        SUM(sales_amount) AS net_sales,
        SUM(positive_units_sold) AS units_sold,
        SUM(gross_profit) AS gross_profit
    FROM sales_clean
    GROUP BY product_no, product_description, product_category
), abc_base AS (
    SELECT
        product_no,
        product_description,
        product_category,
        net_sales,
        units_sold,
        gross_profit,
        GREATEST(net_sales, 0) AS abc_value
    FROM product_sales
), abc_running AS (
    SELECT
        *,
        SUM(abc_value) OVER (
            ORDER BY abc_value DESC, product_no
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_value,
        SUM(abc_value) OVER () AS total_abc_value
    FROM abc_base
)
SELECT
    product_no,
    product_description,
    product_category,
    net_sales,
    units_sold,
    gross_profit,
    abc_value,
    cumulative_value,
    total_abc_value,
    cumulative_value / NULLIF(total_abc_value, 0) AS cumulative_share,
    CASE
        WHEN total_abc_value IS NULL OR total_abc_value = 0 THEN 'C'
        WHEN cumulative_value / total_abc_value <= 0.80 THEN 'A'
        WHEN cumulative_value / total_abc_value <= 0.95 THEN 'B'
        ELSE 'C'
    END AS abc_class
FROM abc_running;

-- B2. Store-product inventory plus 28-day / 90-day demand, slow-moving flag,
-- days of cover and a rule-based stock-risk label.
CREATE OR REPLACE VIEW vw_powerbi_inventory_detail AS
WITH date_bounds AS (
    SELECT MAX(transaction_date) AS data_end_date
    FROM sales_clean
), demand AS (
    SELECT
        i.store,
        i.product_no,
        COALESCE(SUM(
            CASE
                WHEN s.transaction_date >= DATE_SUB(db.data_end_date, INTERVAL 27 DAY)
                 AND s.transaction_date <= db.data_end_date
                THEN s.positive_units_sold ELSE 0
            END
        ), 0) AS units_sold_28d,
        COALESCE(SUM(s.positive_units_sold), 0) AS units_sold_90d
    FROM inventory_current i
    CROSS JOIN date_bounds db
    LEFT JOIN sales_clean s
        ON s.store = i.store
       AND s.product_no = i.product_no
       AND s.transaction_date >= DATE_SUB(db.data_end_date, INTERVAL 89 DAY)
       AND s.transaction_date <= db.data_end_date
    GROUP BY i.store, i.product_no
), inventory_calc AS (
    SELECT
        i.*,
        db.data_end_date,
        COALESCE(d.units_sold_28d, 0) AS units_sold_28d,
        COALESCE(d.units_sold_90d, 0) AS units_sold_90d,
        COALESCE(d.units_sold_28d, 0) / 28.0 AS average_daily_demand_28d,
        CASE
            WHEN COALESCE(d.units_sold_28d, 0) > 0
            THEN i.qty_on_hand / (COALESCE(d.units_sold_28d, 0) / 28.0)
            ELSE NULL
        END AS days_of_cover
    FROM inventory_current i
    CROSS JOIN date_bounds db
    LEFT JOIN demand d
        ON d.store = i.store
       AND d.product_no = i.product_no
)
SELECT
    inventory_calc.*,
    CASE
        WHEN qty_on_hand > 0 AND units_sold_90d = 0 THEN 1
        ELSE 0
    END AS slow_moving_flag,
    CASE
        WHEN qty_on_hand < 0 THEN 'Negative Stock Exception'
        WHEN qty_on_hand = 0 THEN 'Zero Stock - Stockout Candidate'
        WHEN units_sold_28d = 0 THEN 'No Sales in Last 28 Days'
        WHEN days_of_cover <= 7 THEN 'High Risk'
        WHEN days_of_cover <= 14 THEN 'Medium Risk'
        WHEN days_of_cover > 14 THEN 'Low Risk'
        ELSE 'Review'
    END AS stock_risk
FROM inventory_calc;

-- B3. Slow-moving positions only.
CREATE OR REPLACE VIEW vw_powerbi_slow_moving AS
SELECT *
FROM vw_powerbi_inventory_detail
WHERE slow_moving_flag = 1;

-- B4. Monthly sales and profit trend.
CREATE OR REPLACE VIEW vw_powerbi_monthly_sales AS
SELECT
    CAST(DATE_FORMAT(transaction_date, '%Y-%m-01') AS DATE) AS month_start,
    SUM(sales_amount) AS net_sales,
    SUM(gross_profit) AS gross_profit,
    SUM(positive_units_sold) AS positive_units_sold,
    COUNT(*) AS sales_records,
    AVG(return_flag) * 100 AS return_rate_pct
FROM sales_clean
GROUP BY CAST(DATE_FORMAT(transaction_date, '%Y-%m-01') AS DATE);

-- B5. Store-level performance. Sales and inventory are aggregated separately
-- first to prevent join duplication / inflated totals.
CREATE OR REPLACE VIEW vw_powerbi_store_summary AS
WITH store_sales AS (
    SELECT
        store,
        SUM(sales_amount) AS net_sales,
        SUM(gross_profit) AS gross_profit,
        SUM(positive_units_sold) AS units_sold,
        COUNT(*) AS sales_records
    FROM sales_clean
    GROUP BY store
), store_inventory AS (
    SELECT
        store,
        SUM(GREATEST(qty_on_hand, 0)) AS inventory_units,
        SUM(positive_cost_value) AS inventory_cost_value,
        SUM(qty_on_hand = 0) AS zero_stock_positions,
        SUM(qty_on_hand < 0) AS negative_stock_exceptions,
        SUM(slow_moving_flag) AS slow_moving_positions
    FROM vw_powerbi_inventory_detail
    GROUP BY store
)
SELECT
    ss.store,
    ss.net_sales,
    ss.gross_profit,
    ss.units_sold,
    ss.sales_records,
    COALESCE(si.inventory_units, 0) AS inventory_units,
    COALESCE(si.inventory_cost_value, 0) AS inventory_cost_value,
    COALESCE(si.zero_stock_positions, 0) AS zero_stock_positions,
    COALESCE(si.negative_stock_exceptions, 0) AS negative_stock_exceptions,
    COALESCE(si.slow_moving_positions, 0) AS slow_moving_positions
FROM store_sales ss
LEFT JOIN store_inventory si ON ss.store = si.store;

-- B6. Supplier inventory exposure and exceptions.
CREATE OR REPLACE VIEW vw_powerbi_supplier_summary AS
SELECT
    supplier,
    SUM(GREATEST(qty_on_hand, 0)) AS inventory_units,
    SUM(positive_cost_value) AS inventory_cost_value,
    COUNT(*) AS product_store_positions,
    COUNT(DISTINCT product_no) AS distinct_products,
    SUM(qty_on_hand = 0) AS zero_stock_positions,
    SUM(qty_on_hand < 0) AS negative_stock_exceptions,
    SUM(slow_moving_flag) AS slow_moving_positions
FROM vw_powerbi_inventory_detail
GROUP BY supplier;

-- B7. Stock-risk summary for Power BI.
CREATE OR REPLACE VIEW vw_powerbi_stock_risk_summary AS
SELECT
    stock_risk,
    COUNT(*) AS inventory_positions,
    SUM(GREATEST(qty_on_hand, 0)) AS positive_stock_units,
    SUM(positive_cost_value) AS inventory_cost_value
FROM vw_powerbi_inventory_detail
GROUP BY stock_risk;

/* ============================================================
   C. RUN THESE QUERIES TO REVIEW OUTPUTS
   ============================================================ */

SELECT * FROM vw_powerbi_abc ORDER BY abc_value DESC;
SELECT * FROM vw_powerbi_slow_moving ORDER BY positive_cost_value DESC LIMIT 100;
SELECT * FROM vw_powerbi_store_summary ORDER BY net_sales DESC;
SELECT * FROM vw_powerbi_supplier_summary ORDER BY inventory_cost_value DESC;
SELECT * FROM vw_powerbi_stock_risk_summary ORDER BY inventory_positions DESC;
SELECT * FROM vw_powerbi_monthly_sales ORDER BY month_start;

-- Power BI can connect directly to these views; no need to export them again.
