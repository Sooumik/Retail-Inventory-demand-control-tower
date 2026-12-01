# Retail Inventory & Demand Control Tower

### End-to-End Data Analytics Project | Python • MySQL • Power BI

## Project Overview

Retail businesses need to balance product availability with inventory investment. Excess stock can tie up working capital, while insufficient stock can lead to missed sales opportunities.

This project develops a Retail Inventory & Demand Control Tower to analyze sales performance, evaluate inventory health, identify slow-moving products, classify products by sales contribution, and support data-driven inventory planning.

## Business Objectives

- Monitor sales and gross profit performance.
- Identify products with high sales contribution using ABC analysis.
- Detect slow-moving and potentially excess inventory.
- Monitor inventory risk using Days of Cover.
- Compare store and supplier performance.
- Explore demand forecasting to support replenishment planning.

## Technology Stack

| Tool | Purpose |
|---|---|
| Python | Data cleaning, exploratory analysis and forecasting |
| Pandas, NumPy | Data transformation and analysis |
| MySQL | Data storage, validation and analytical views |
| Power BI | Interactive business intelligence dashboard |
| DAX | KPI calculations and measures |
| Jupyter Notebook | Analysis workflow and documentation |

## Project Workflow

1. Data preparation and cleaning using Python.
2. Exploratory Data Analysis and business analysis.
3. Database creation and data loading using MySQL.
4. SQL analytical views for sales, inventory, suppliers and stores.
5. Power BI dashboard development.
6. Inventory risk classification and ABC analysis.
7. Demand forecasting experimentation.
8. Business recommendations and reporting.

## Key Analytical Areas

**Sales Performance:** Sales, gross profit, units sold, monthly trends and returns.

**Inventory Management:** Inventory cost, stock quantities, Days of Cover and stock-risk classification.

**ABC Analysis:** Product classification using cumulative sales contribution, with 80% and 95% thresholds.

**Slow-Moving Inventory:** Identification of products with positive stock but no sales in the latest 90-day analysis window.

**Supplier & Store Analysis:** Comparison of inventory exposure, sales performance and stock exceptions.

**Demand Planning:** Short-horizon demand forecasting experimentation.

## Selected Dataset Findings

The prepared analytical dataset contains:

- 125,751 sales records.
- 22,701 store-product inventory positions.
- Approximately 10.48 million in sales value.
- Approximately 4.63 million in gross profit.
- 12,706 slow-moving inventory positions.

The slow-moving positions represent approximately 1.15 million, or 63% of positive inventory value.

*Financial figures are expressed in the source dataset's currency units. The sales analysis period ends on 24 April 2026. Figures should be interpreted within that period.*

## Repository Structure

- `Python/` – Jupyter Notebook and analysis.
- `SQL/` – Database setup, import and analytical SQL scripts.
- `PowerBI/` – Interactive Power BI dashboard.
- `Project_Report/` – Detailed project report.
- `Dashboard_Screenshots/` – Dashboard previews.

## Business Value

The project demonstrates how different analytics technologies can work together to turn retail sales and inventory data into actionable business insights.

It supports better visibility into stock risk, product performance, inventory exposure and demand planning.

## Limitations

- Days of Cover uses recent 28-day demand.
- Slow-moving classification uses a 90-day sales window.
- Stock-risk categories are rule-based indicators, not guaranteed stockout predictions.
- Forecasting is an experimental prototype and requires further validation before operational use.
- Results depend on the quality and coverage of the source data.

## Author

**Data Analytics Portfolio Project**

Tools: Python | SQL | Power BI | DAX | Data Analytics
