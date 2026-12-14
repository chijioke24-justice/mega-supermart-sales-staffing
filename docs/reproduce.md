# Reproduction Guide

## Project Requirements

To explore this project, you will need:

- PostgreSQL
- A SQL editor such as pgAdmin
- Microsoft Power BI Desktop
- The project SQL scripts and management briefing

## Database Preparation

1. Create or connect to a PostgreSQL database.
2. Prepare the required source tables and import the authorized source datasets.
3. Review the SQL scripts before execution.
4. Execute the table creation, staging, and validation sections in their dependency order.
5. Execute the relevant sales, workforce, and footfall analysis queries after the required tables and views are available.

## SQL Scripts

- `sales_staffing_analysis.sql` — Main data preparation, validation, sales, and workforce analysis.
- `store_footfall_analysis.sql` — Store footfall patterns and footfall-sales analysis.

**Important:** The scripts contain repeated table creation statements and may depend on previously created database objects. Do not execute the entire scripts blindly in a live database. Review dependencies and existing tables first.

## Power BI Dashboard

The Power BI dashboard is hosted on OneDrive. Use the dashboard link provided in the main project README.

Open the downloaded `.pbix` file using Power BI Desktop.

## Data Availability

The original source datasets are not included in this public repository. Reproduction therefore requires authorized access to the relevant source data.

## Analytical Considerations

- Missing visitor counts should remain missing rather than being treated as zero.
- Unknown product references should be investigated rather than assigned invented categories.
- Apply consistent transaction-type filters when comparing sales with footfall.
- Correlation indicates association, not causation.
