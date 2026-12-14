# Mega Supermart Sales, Staffing & Store Operations Analysis

## Project Overview

This project analyzes Mega Supermart's sales transactions, workforce information, staffing operations, and store footfall using SQL and Power BI.

The objective was to prepare and validate business data, investigate sales and workforce performance, examine customer traffic patterns, and develop insights that can support operational and management decisions.

## Business Questions

This project explores the following questions:

- How are sales and gross profit distributed across stores?
- What data-quality issues exist within the sales and operational datasets?
- How do workforce composition, working hours, overtime, and absence patterns vary?
- How does customer footfall differ across stores, months, weekdays, and hours?
- What relationship exists between customer footfall and sales performance?
- How can business intelligence dashboards support operational monitoring?

## Tools and Technologies

- **PostgreSQL / SQL:** Data import, staging, cleaning, validation, joins, aggregations, and business analysis.
- **Power BI:** Dashboard development, KPI reporting, and business visualization.
- **Excel / CSV:** Source data preparation and import.

## Data Sources and Scope

The project worked with several Mega Supermart business datasets, including:

- Employees
- Stores
- Products
- Sales transactions
- Sales line items
- Staff shifts
- Store footfall

The analysis covered sales performance, workforce operations, and hourly customer footfall across the available store records.

The original source datasets are not included in this public repository.

## Methodology

### 1. Data Import and Preparation

Created raw and staging database tables for the business datasets and checked successful data loading.

### 2. Data Cleaning and Validation

Performed checks for:
- Missing values
- Duplicate transaction identifiers
- Invalid transaction timestamps
- Invalid numerical values
- Product and store reference integrity
- Duplicate staff-shift records
- Missing customer footfall observations

Original staging data was preserved while cleaning decisions were documented.

### 3. Sales Analysis

Developed sales analysis using transaction and line-item data, including:

- Net sales
- Gross profit
- Discounts
- Units sold
- Returns
- Monthly sales performance
- Store-level sales comparisons

### 4. Workforce and Staffing Analysis

Explored workforce and operational measures, including:

- Employee distribution by store and department
- Employment type
- Staff working hours
- Overtime
- Labour costs
- Absence patterns

### 5. Store Footfall Analysis

Examined customer traffic using hourly visitor records.

The analysis included:
- Monthly footfall by store
- Visitor traffic by hour
- Visitor traffic by weekday
- Daily footfall and sales comparisons
- Footfall and sales correlation

### 6. Power BI Dashboard

Used Power BI to communicate business performance through KPI cards, store comparisons, and operational visualizations.

## Key Data Quality Findings

The recorded SQL validation identified:

| Area | Finding |
|---|---|
| Sales transactions | 1,000,004 staging records |
| Transaction types | 975,004 sales and 25,000 returns |
| Invalid timestamps | 2 records |
| Duplicate transaction IDs | 4 IDs appearing twice as exact copies |
| Sales line items | 2,422,363 records |
| Product references | 5 records referenced unknown product PR9999 |
| Products | 300 products loaded |
| Staff shifts | 258,799 staging records |
| Store footfall | 48,188 hourly records across 11 stores |
| Missing footfall values | 12 NULL visitor counts at ST01 |

The missing visitor counts were preserved rather than incorrectly treated as zero. Unknown product references were also retained for investigation.

## Key Business Findings

- Vancouver (ST04) recorded the highest reported store net sales at approximately **CAD 57.69 million**, with gross profit of approximately **CAD 22.85 million**.
- Calgary (ST01) followed with approximately **CAD 47.07 million** in net sales and **CAD 17.64 million** in gross profit.
- Saskatoon recorded the lowest reported store net sales among the listed stores, at approximately **CAD 4.99 million**.
- The SQL analysis included workforce measures such as labour cost, working hours, overtime, and absence.
- The daily footfall-sales analysis reported a Pearson correlation of 0.9861 across 365 matched days. This indicates a strong positive association in the analyzed totals, not proof of causation.

## Recommendations

1. Monitor store-level sales and profitability to identify differences in business performance.
2. Investigate unknown product references and strengthen product master-data controls.
3. Resolve missing footfall observations where possible.
4. Review staffing, overtime, and labour costs alongside store operating patterns.
5. Apply consistent transaction-type filters when comparing sales with footfall.
6. Maintain regular data-quality checks before refreshing management dashboards.

## Limitations and Data Considerations

- The 12 missing visitor observations were not interpreted as zero traffic.
- The five unknown product references require verification.
- Some dashboard KPI values require reconciliation against the final Power BI model and measure definitions.
- The daily footfall-sales comparison in the updated SQL analysis includes all transaction types, unlike certain other analyses that filter to Sale transactions only.
- The reported correlation indicates association, not causation.
- The SQL script contains repeated table creation sections, so it should be executed in the appropriate dependency order rather than blindly run from beginning to end.

## Repository Contents

The repository contains the SQL analysis scripts, Power BI dashboard, and management briefing.

- `sales_staffing_analysis.sql` — Main SQL data preparation, validation, sales, and workforce analysis.
- `store_footfall_analysis.sql` — Dedicated store footfall and sales relationship analysis.
- `sales_staffing_dashboard.pbix` — Interactive Power BI dashboard.
- `task2_management_briefing.docx` — Management briefing and analytical findings.

## Author

**Chijioke Justice**

Aspiring Data Analyst | SQL | Python | Power BI

[GitHub Profile](https://github.com/chijioke24-justice)

## Power BI Dashboard

The interactive Power BI dashboard is hosted on OneDrive because its file size exceeds GitHub's browser upload limit.

[View or download the Task 2 Power BI Dashboard](https://1drv.ms/u/c/ed55942612526127/IQDUMlKJADGNRJXNmUGMznfGARFRmFWRXSJkSA5NE2hrdXs?e=X2C8IP)
