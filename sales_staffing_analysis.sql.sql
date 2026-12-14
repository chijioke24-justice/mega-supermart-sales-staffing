-- ==========================================
-- MEGA SUPERMART TASK 2
-- DATA IMPORT AND PREPARATION
-- ==========================================

-- 1. EMPLOYEES TABLE

CREATE TABLE raw_employees (
    EmployeeID TEXT PRIMARY KEY,
    SourceRecordID TEXT,
    StoreID TEXT,
    Department TEXT,
    JobTitle TEXT,
    Gender TEXT,
    BirthDate TEXT,
    HireDate TEXT,
    AgeYears INTEGER,
    LengthOfServiceYears REAL,
    EmploymentType TEXT,
    HourlyRateCAD REAL,
    Task1ScheduledHours2025 REAL,
    Task1AbsentHours REAL,
    Task1AbsenceRate REAL,
    Task2ScheduledHours2025 REAL,
    Task2AbsentHours2025 REAL,
    AbsenceValueBasis TEXT
);

SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
AND table_name = 'raw_employees';

-- ==========================================
-- EMPLOYEES DATA IMPORT VERIFICATION
-- ==========================================

-- Check total number of imported employees
SELECT COUNT(*) AS total_employees
FROM raw_employees;

-- Preview first five employee records
SELECT *
FROM raw_employees
LIMIT 5;

-- ==========================================
-- EMPLOYEES DATA QUALITY CHECKS
-- ==========================================

-- Check missing values in important columns

SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE employeeid IS NULL) AS missing_employee_id,
    COUNT(*) FILTER (WHERE storeid IS NULL) AS missing_store_id,
    COUNT(*) FILTER (WHERE department IS NULL) AS missing_department,
    COUNT(*) FILTER (WHERE hourlyratecad IS NULL) AS missing_hourly_rate
FROM raw_employees;

-- Check for duplicate EmployeeIDs

SELECT
    employeeid,
    COUNT(*) AS occurrence
FROM raw_employees
GROUP BY employeeid
HAVING COUNT(*) > 1;

-- Check for invalid numerical values

SELECT *
FROM raw_employees
WHERE
    ageyears < 0
    OR lengthofserviceyears < 0
    OR hourlyratecad <= 0
    OR task1scheduledhours2025 < 0
    OR task2scheduledhours2025 < 0
    OR task2absenthours2025 < 0;

CREATE TABLE raw_stores (
    StoreID TEXT PRIMARY KEY,
    StoreName TEXT,
    City TEXT,
    Province TEXT,
    BusinessUnit TEXT,
    Division TEXT,
    FloorAreaSqFt INTEGER,
    OpeningHour INTEGER,
    ClosingHour INTEGER
);

-- =========================================
-- 3. STORES DATA QUALITY CHECKS
-- =========================================

-- Check for missing values
SELECT
    COUNT(*) AS total_stores,
    COUNT(*) FILTER (WHERE storeid IS NULL) AS missing_store_id,
    COUNT(*) FILTER (WHERE storename IS NULL) AS missing_store_name,
    COUNT(*) FILTER (WHERE city IS NULL) AS missing_city,
    COUNT(*) FILTER (WHERE province IS NULL) AS missing_province
FROM raw_stores;


-- Check for duplicate StoreIDs
SELECT
    storeid,
    COUNT(*) AS occurrence
FROM raw_stores
GROUP BY storeid
HAVING COUNT(*) > 1;


-- Check for invalid store details
SELECT *
FROM raw_stores
WHERE
    floorareasqft <= 0
    OR openinghour < 0
    OR closinghour > 24
    OR openinghour >= closinghour;

    -- =========================================
-- 4. EMPLOYEE-TO-STORE REFERENTIAL INTEGRITY
-- =========================================

SELECT
    e.employeeid,
    e.storeid
FROM raw_employees AS e
LEFT JOIN raw_stores AS s
    ON e.storeid = s.storeid
WHERE s.storeid IS NULL;

-- =========================================
-- 5. CREATE RAW PRODUCTS TABLE
-- =========================================

CREATE TABLE raw_products (
    ProductID TEXT PRIMARY KEY,
    ProductName TEXT,
    Category TEXT,
    StandardUnitCostCAD NUMERIC(10,2),
    ListPriceCAD NUMERIC(10,2)
);

-- =========================================
-- 6. PRODUCTS DATA QUALITY CHECKS
-- =========================================

-- Check for missing values
SELECT
    COUNT(*) AS total_products,
    COUNT(*) FILTER (WHERE productid IS NULL) AS missing_product_id,
    COUNT(*) FILTER (WHERE productname IS NULL) AS missing_product_name,
    COUNT(*) FILTER (WHERE category IS NULL) AS missing_category,
    COUNT(*) FILTER (WHERE standardunitcostcad IS NULL) AS missing_unit_cost,
    COUNT(*) FILTER (WHERE listpricecad IS NULL) AS missing_list_price
FROM raw_products;

-- =========================================
-- 7. CREATE RAW SALES TRANSACTIONS TABLE
-- =========================================

CREATE TABLE raw_sales_transactions (
    TransactionID TEXT PRIMARY KEY,
    StoreID TEXT,
    TransactionDateTime TIMESTAMP,
    TransactionType TEXT,
    OriginalTransactionID TEXT
);

-- =========================================
-- 8. CREATE SALES TRANSACTIONS STAGING TABLE
-- =========================================

CREATE TABLE stg_sales_transactions (
    TransactionID TEXT,
    StoreID TEXT,
    TransactionDateTime TEXT,
    TransactionType TEXT,
    OriginalTransactionID TEXT
);

-- Data quality finding:
-- SalesTransactions contains 2 records with invalid timestamps.
-- TX00000251 and TX00000901.
-- Both records have TransactionType = 'Sale' and StoreID = 'ST01'.
-- Original records are preserved in stg_sales_transactions.

-- =========================================
-- 9. SALES TRANSACTION DATA QUALITY CHECKS
-- =========================================

-- Check duplicate transaction IDs
SELECT
    transactionid,
    COUNT(*) AS occurrence
FROM stg_sales_transactions
GROUP BY transactionid
HAVING COUNT(*) > 1;

-- Inspect duplicate transaction records
SELECT *
FROM stg_sales_transactions
WHERE transactionid IN (
    SELECT transactionid
    FROM stg_sales_transactions
    GROUP BY transactionid
    HAVING COUNT(*) > 1
)
ORDER BY transactionid;

-- Duplicate transaction investigation:
-- Four TransactionIDs occur twice.
-- Both records for each ID are identical.
-- Affected IDs:
-- TX00000071
-- TX00000411
-- TX00001501
-- TX00003001
-- Eight records are involved in total.
-- No records deleted; original staging data preserved.

/*
SALES TRANSACTIONS - INITIAL DATA QUALITY FINDINGS

Total staging records: 1,000,004
Sale records: 975,004
Return records: 25,000

Invalid transaction timestamps: 2
Duplicate TransactionIDs: 4
Each duplicate TransactionID occurs twice.
The duplicate rows were inspected and confirmed to be exact copies.

The original raw staging data is preserved.
Cleaning will be performed separately after validation.
*/

/*
ORIGINAL TRANSACTION REFERENCE CHECK

All 25,000 Return records have an OriginalTransactionID
that matches an existing transaction in the staging table.

Further validation is required to confirm that each referenced
transaction is a Sale.
*/

CREATE TABLE stg_sales_line_items (
    SalesLineID TEXT,
    TransactionID TEXT,
    ProductID TEXT,
    Quantity TEXT,
    UnitPriceCAD TEXT,
    DiscountAmountCAD TEXT,
    UnitCostAtSaleCAD TEXT,
    OriginalSalesLineID TEXT
);

/*
SALES LINE ITEMS - QUANTITY VALIDATION

Total records: 2,422,363
Duplicate SalesLineIDs: 0
Invalid numeric values: 0
Invalid sale/return quantity records: 0

Sale quantities are positive.
Return quantities are negative.
*/

/*
PRODUCT REFERENCE VALIDATION

Five sales line records reference ProductID PR9999,
which does not exist in raw_products.

Affected SalesLineIDs:
SL000000601
SL000004001
SL000008001
SL000012001
SL000016001

These records are flagged for investigation.
No records have been deleted or modified.
*/

/*
UNMATCHED PRODUCT REFERENCE

Five sales lines reference PR9999, which is absent
from raw_products.

All five records are Sale transactions.
Their quantities, selling prices and historical costs
are available and valid.

Decision:
Preserve the five records for financial calculations.
Flag their product category as unknown.
Do not invent a product classification.
*/

WITH unique_transactions AS (
    SELECT DISTINCT
        transactionid,
        transactiontype
    FROM stg_sales_transactions
)
SELECT
    t.transactiontype,
    COUNT(*) AS invalid_reference_records
FROM stg_sales_line_items AS l
JOIN unique_transactions AS t
    ON l.transactionid = t.transactionid
WHERE
    (t.transactiontype = 'Return'
        AND (l.originalsaleslineid IS NULL
             OR TRIM(l.originalsaleslineid) = ''))
    OR
    (t.transactiontype = 'Sale'
        AND l.originalsaleslineid IS NOT NULL
        AND TRIM(l.originalsaleslineid) <> '')
GROUP BY t.transactiontype;

SELECT
    r.saleslineid AS return_line_id,
    r.originalsaleslineid,
    rt.storeid AS return_store,
    ot.storeid AS original_store,
    ot.transactiontype AS original_type,
    r.productid AS return_product,
    s.productid AS original_product
FROM stg_sales_line_items AS r
JOIN stg_sales_transactions AS rt
    ON r.transactionid = rt.transactionid
JOIN stg_sales_line_items AS s
    ON r.originalsaleslineid = s.saleslineid
JOIN stg_sales_transactions AS ot
    ON s.transactionid = ot.transactionid
WHERE
    ot.transactiontype <> 'Sale'
    OR rt.originaltransactionid <> s.transactionid
    OR rt.storeid <> ot.storeid
    OR r.productid <> s.productid;

    SELECT
    r.saleslineid AS return_line_id,
    rt.transactiondatetime AS return_date,
    ot.transactiondatetime AS original_sale_date,
    rt.transactiondatetime::TIMESTAMP::DATE -
        ot.transactiondatetime::TIMESTAMP::DATE AS days_until_return
FROM stg_sales_line_items AS r
JOIN stg_sales_transactions AS rt
    ON r.transactionid = rt.transactionid
JOIN stg_sales_line_items AS s
    ON r.originalsaleslineid = s.saleslineid
JOIN stg_sales_transactions AS ot
    ON s.transactionid = ot.transactionid
WHERE
    rt.transactiontype = 'Return'
    AND (
        rt.transactiondatetime::TIMESTAMP::DATE -
            ot.transactiondatetime::TIMESTAMP::DATE < 1
        OR rt.transactiondatetime::TIMESTAMP::DATE -
            ot.transactiondatetime::TIMESTAMP::DATE > 28
        OR EXTRACT(YEAR FROM rt.transactiondatetime::TIMESTAMP) <> 2025
        OR EXTRACT(YEAR FROM ot.transactiondatetime::TIMESTAMP) <> 2025
    );

    SELECT
    originalsaleslineid,
    COUNT(*) AS return_count
FROM stg_sales_line_items
WHERE originalsaleslineid IS NOT NULL
  AND TRIM(originalsaleslineid) <> ''
GROUP BY originalsaleslineid
HAVING COUNT(*) > 1;

SELECT *
FROM stg_sales_line_items
WHERE
    unitpricecad::NUMERIC <= 0
    OR unitcostatsalecad::NUMERIC <= 0
    OR discountamountcad::NUMERIC < 0;

    SELECT *
FROM stg_sales_line_items
WHERE
    unitpricecad::NUMERIC <= 0
    OR unitcostatsalecad::NUMERIC <= 0;

    SELECT
    t.transactiontype,
    COUNT(*) AS invalid_discount_records
FROM stg_sales_line_items AS l
JOIN (
    SELECT DISTINCT transactionid, transactiontype
    FROM stg_sales_transactions
) AS t
    ON l.transactionid = t.transactionid
WHERE
    (t.transactiontype = 'Sale'
        AND l.discountamountcad::NUMERIC < 0)
    OR
    (t.transactiontype = 'Return'
        AND l.discountamountcad::NUMERIC > 0)
GROUP BY t.transactiontype;

SELECT
    r.saleslineid AS return_line_id,
    s.saleslineid AS original_line_id,
    r.discountamountcad AS return_discount,
    s.discountamountcad AS original_discount,
    r.unitcostatsalecad AS return_unit_cost,
    s.unitcostatsalecad AS original_unit_cost
FROM stg_sales_line_items AS r
JOIN stg_sales_line_items AS s
    ON r.originalsaleslineid = s.saleslineid
WHERE
    r.discountamountcad::NUMERIC
        <> -s.discountamountcad::NUMERIC
    OR
    r.unitcostatsalecad::NUMERIC
        <> s.unitcostatsalecad::NUMERIC;

        

        DROP TABLE IF EXISTS stg_staff_shifts;

CREATE TABLE stg_staff_shifts (
    ShiftID TEXT,
    EmployeeID TEXT,
    StoreID TEXT,
    ShiftDate TEXT,
    StartTime TEXT,
    EndTime TEXT,
    ScheduledHours TEXT,
    WorkedHours TEXT,
    AbsentHours TEXT,
    OvertimeHours TEXT,
    LabourCostCAD TEXT
);

SELECT
    shiftid,
    COUNT(*) AS occurrence
FROM stg_staff_shifts
GROUP BY shiftid
HAVING COUNT(*) > 1;

SELECT
    sh.shiftid,
    sh.employeeid,
    sh.storeid
FROM stg_staff_shifts AS sh
LEFT JOIN raw_employees AS e
    ON sh.employeeid = e.employeeid
LEFT JOIN raw_stores AS s
    ON sh.storeid = s.storeid
WHERE e.employeeid IS NULL
   OR s.storeid IS NULL;

   SELECT *
FROM stg_staff_shifts
WHERE scheduledhours !~ '^[0-9]+(\.[0-9]+)?$'
   OR workedhours !~ '^[0-9]+(\.[0-9]+)?$'
   OR absenthours !~ '^[0-9]+(\.[0-9]+)?$'
   OR overtimehours !~ '^[0-9]+(\.[0-9]+)?$'
   OR labourcostcad !~ '^[0-9]+(\.[0-9]+)?$';

   SELECT
    shiftid,
    scheduledhours,
    scheduledhours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_scheduled,
    workedhours,
    workedhours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_worked,
    absenthours,
    absenthours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_absent,
    overtimehours,
    overtimehours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_overtime,
    labourcostcad,
    labourcostcad !~ '^[0-9]+(\.[0-9]+)?$' AS bad_labour_cost
FROM stg_staff_shifts
WHERE scheduledhours !~ '^[0-9]+(\.[0-9]+)?$'
   OR workedhours !~ '^[0-9]+(\.[0-9]+)?$'
   OR absenthours !~ '^[0-9]+(\.[0-9]+)?$'
   OR overtimehours !~ '^[0-9]+(\.[0-9]+)?$'
   OR labourcostcad !~ '^[0-9]+(\.[0-9]+)?$';

   SELECT
    shiftid,
    scheduledhours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_scheduled,
    workedhours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_worked,
    absenthours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_absent,
    overtimehours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_overtime,
    labourcostcad !~ '^[0-9]+(\.[0-9]+)?$' AS bad_labour_cost
FROM stg_staff_shifts
WHERE scheduledhours !~ '^[0-9]+(\.[0-9]+)?$'
   OR workedhours !~ '^[0-9]+(\.[0-9]+)?$'
   OR absenthours !~ '^[0-9]+(\.[0-9]+)?$'
   OR overtimehours !~ '^[0-9]+(\.[0-9]+)?$'
   OR labourcostcad !~ '^[0-9]+(\.[0-9]+)?$';

   SELECT
    shiftid,
    absenthours,
    overtimehours,
    labourcostcad
FROM stg_staff_shifts
WHERE shiftid IN (
    'SH0000081',
    'SH0000421',
    'SH0000911'
);

SELECT *
FROM stg_staff_shifts
WHERE shiftid IN (
    'SH0000081',
    'SH0000421',
    'SH0000911'
);

SELECT
    ordinal_position,
    column_name,
    data_type,
    is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'stg_staff_shifts'
ORDER BY ordinal_position;


SELECT COUNT(*) AS total_staff_shift_records
FROM public.stg_staff_shifts;


SELECT
    ordinal_position,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'stg_staff_shifts'
ORDER BY ordinal_position;


SELECT
    COUNT(*) AS duplicate_row_groups
FROM (
    SELECT TO_JSONB(s) AS complete_record
    FROM public.stg_staff_shifts AS s
    GROUP BY TO_JSONB(s)
    HAVING COUNT(*) > 1
) AS duplicates;


SELECT
    TO_JSONB(s) AS duplicate_record,
    COUNT(*) AS occurrences
FROM public.stg_staff_shifts AS s
GROUP BY TO_JSONB(s)
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;


SELECT
    COUNT(*) AS duplicate_row_groups
FROM (
    SELECT TO_JSONB(s) AS complete_record
    FROM public.stg_staff_shifts AS s
    GROUP BY TO_JSONB(s)
    HAVING COUNT(*) > 1
) AS duplicates;


WITH grouped_records AS (
    SELECT
        TO_JSONB(s) AS complete_record,
        COUNT(*) AS occurrences
    FROM public.stg_staff_shifts AS s
    GROUP BY TO_JSONB(s)
)
SELECT
    (SELECT COUNT(*)
     FROM public.stg_staff_shifts) AS total_rows,

    COUNT(*) AS distinct_row_groups,

    COUNT(*) FILTER (
        WHERE occurrences > 1
    ) AS duplicate_groups,

    COALESCE(
        SUM(occurrences) FILTER (
            WHERE occurrences > 1
        ), 0
    ) AS rows_in_duplicate_groups,

    COALESCE(
        SUM(occurrences - 1) FILTER (
            WHERE occurrences > 1
        ), 0
    ) AS excess_duplicate_rows

FROM grouped_records;


SELECT
    occurrences,
    COUNT(*) AS number_of_distinct_records
FROM (
    SELECT
        TO_JSONB(s) AS complete_record,
        COUNT(*) AS occurrences
    FROM public.stg_staff_shifts AS s
    GROUP BY TO_JSONB(s)
) AS grouped_records
GROUP BY occurrences
ORDER BY occurrences;


DROP TABLE IF EXISTS public.clean_staff_shifts;

CREATE TABLE public.clean_staff_shifts AS
SELECT DISTINCT *
FROM public.stg_staff_shifts;


SELECT
    (SELECT COUNT(*)
     FROM public.stg_staff_shifts) AS staging_rows,

    (SELECT COUNT(*)
     FROM public.clean_staff_shifts) AS cleaned_rows;

    

SELECT
    fields.column_name,
    COUNT(*) FILTER (
        WHERE fields.column_value IS NULL
           OR BTRIM(fields.column_value) = ''
    ) AS missing_values,
    COUNT(*) AS total_records
FROM public.clean_staff_shifts AS s
CROSS JOIN LATERAL
    JSONB_EACH_TEXT(TO_JSONB(s))
    AS fields(column_name, column_value)
GROUP BY fields.column_name
ORDER BY missing_values DESC;


SELECT
    TO_JSONB(s)->>'shiftid' AS shift_id,
    COUNT(*) AS occurrences
FROM public.clean_staff_shifts AS s
GROUP BY TO_JSONB(s)->>'shiftid'
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;


SELECT
    ordinal_position,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'clean_staff_shifts'
ORDER BY ordinal_position;


SELECT
    MIN(shiftdate) AS earliest_shift_date,
    MAX(shiftdate) AS latest_shift_date,
    COUNT(DISTINCT shiftdate) AS distinct_shift_dates,
    COUNT(*) AS total_shift_records
FROM public.clean_staff_shifts;



WITH converted AS (
    SELECT
        NULLIF(TRIM(scheduledhours), '') AS scheduled_text,
        NULLIF(TRIM(regularhours), '') AS regular_text,
        NULLIF(TRIM(overtimehours), '') AS overtime_text,
        NULLIF(TRIM(labourcostcad), '') AS labourcost_text
    FROM public.clean_staff_shifts
),
numeric_values AS (
    SELECT
        CASE
            WHEN scheduled_text ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN scheduled_text::NUMERIC
        END AS scheduled_hours,

        CASE
            WHEN regular_text ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN regular_text::NUMERIC
        END AS regular_hours,

        CASE
            WHEN overtime_text ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN overtime_text::NUMERIC
        END AS overtime_hours,

        CASE
            WHEN labourcost_text ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN labourcost_text::NUMERIC
        END AS labour_cost
    FROM converted
)
SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE scheduled_hours < 0
    ) AS negative_scheduled_hours,

    COUNT(*) FILTER (
        WHERE regular_hours < 0
    ) AS negative_regular_hours,

    COUNT(*) FILTER (
        WHERE overtime_hours < 0
    ) AS negative_overtime_hours,

    COUNT(*) FILTER (
        WHERE labour_cost < 0
    ) AS negative_labour_costs,

    COUNT(*) FILTER (
        WHERE scheduled_hours IS NULL
    ) AS missing_or_invalid_scheduled_hours,

    COUNT(*) FILTER (
        WHERE regular_hours IS NULL
    ) AS missing_or_invalid_regular_hours,

    COUNT(*) FILTER (
        WHERE overtime_hours IS NULL
    ) AS missing_or_invalid_overtime_hours,

    COUNT(*) FILTER (
        WHERE labour_cost IS NULL
    ) AS missing_or_invalid_labour_costs

FROM numeric_values;


SELECT
    ordinal_position,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'clean_staff_shifts'
ORDER BY ordinal_position;


SELECT DISTINCT
    fields.key AS actual_column_name
FROM public.clean_staff_shifts AS s
CROSS JOIN LATERAL
    JSONB_EACH(TO_JSONB(s)) AS fields(key, value)
ORDER BY actual_column_name;



WITH converted AS (
    SELECT
        TO_JSONB(s)->>'scheduledhours' AS scheduled_text,
        TO_JSONB(s)->>'absenthours' AS absent_text,
        TO_JSONB(s)->>'overtimehours' AS overtime_text,
        TO_JSONB(s)->>'labourcostcad' AS labour_text
    FROM public.clean_staff_shifts AS s
),

numeric_values AS (
    SELECT
        CASE WHEN TRIM(scheduled_text) ~ '^-?[0-9]+(\.[0-9]+)?$'
             THEN scheduled_text::NUMERIC END AS scheduled_hours,

        CASE WHEN TRIM(absent_text) ~ '^-?[0-9]+(\.[0-9]+)?$'
             THEN absent_text::NUMERIC END AS absent_hours,

        CASE WHEN TRIM(overtime_text) ~ '^-?[0-9]+(\.[0-9]+)?$'
             THEN overtime_text::NUMERIC END AS overtime_hours,

        CASE WHEN TRIM(labour_text) ~ '^-?[0-9]+(\.[0-9]+)?$'
             THEN labour_text::NUMERIC END AS labour_cost
    FROM converted
)

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE scheduled_hours < 0
    ) AS negative_scheduled_hours,

    COUNT(*) FILTER (
        WHERE absent_hours < 0
    ) AS negative_absent_hours,

    COUNT(*) FILTER (
        WHERE overtime_hours < 0
    ) AS negative_overtime_hours,

    COUNT(*) FILTER (
        WHERE labour_cost < 0
    ) AS negative_labour_costs,

    COUNT(*) FILTER (
        WHERE scheduled_hours IS NULL
    ) AS missing_or_invalid_scheduled_hours,

    COUNT(*) FILTER (
        WHERE absent_hours IS NULL
    ) AS missing_or_invalid_absent_hours,

    COUNT(*) FILTER (
        WHERE overtime_hours IS NULL
    ) AS missing_or_invalid_overtime_hours,

    COUNT(*) FILTER (
        WHERE labour_cost IS NULL
    ) AS missing_or_invalid_labour_costs

FROM numeric_values;

SELECT
    ordinal_position,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
AND table_name = 'clean_staff_shifts'
ORDER BY ordinal_position;



WITH source_data AS (
    SELECT
        TO_JSONB(s)->>'scheduledhours' AS scheduled,
        TO_JSONB(s)->>'workedhours' AS worked,
        TO_JSONB(s)->>'overtimehours' AS overtime,
        TO_JSONB(s)->>'absenthours' AS absent,
        TO_JSONB(s)->>'labourcostcad' AS labour
    FROM public.clean_staff_shifts s
),

converted AS (
    SELECT
        CASE WHEN TRIM(scheduled) ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN scheduled::NUMERIC END AS scheduled_hours,

        CASE WHEN TRIM(worked) ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN worked::NUMERIC END AS worked_hours,

        CASE WHEN TRIM(overtime) ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN overtime::NUMERIC END AS overtime_hours,

        CASE WHEN TRIM(absent) ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN absent::NUMERIC END AS absent_hours,

        CASE WHEN TRIM(labour) ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN labour::NUMERIC END AS labour_cost
    FROM source_data
)

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (WHERE scheduled_hours < 0)
        AS negative_scheduled_hours,

    COUNT(*) FILTER (WHERE worked_hours < 0)
        AS negative_worked_hours,

    COUNT(*) FILTER (WHERE overtime_hours < 0)
        AS negative_overtime_hours,

    COUNT(*) FILTER (WHERE absent_hours < 0)
        AS negative_absent_hours,

    COUNT(*) FILTER (WHERE labour_cost < 0)
        AS negative_labour_costs,

    COUNT(*) FILTER (WHERE scheduled_hours IS NULL)
        AS missing_or_invalid_scheduled_hours,

    COUNT(*) FILTER (WHERE worked_hours IS NULL)
        AS missing_or_invalid_worked_hours,

    COUNT(*) FILTER (WHERE overtime_hours IS NULL)
        AS missing_or_invalid_overtime_hours,

    COUNT(*) FILTER (WHERE absent_hours IS NULL)
        AS missing_or_invalid_absent_hours,

    COUNT(*) FILTER (WHERE labour_cost IS NULL)
        AS missing_or_invalid_labour_costs

FROM converted;



WITH source_data AS (
    SELECT
        TO_JSONB(s)->>'workedhours' AS worked,
        TO_JSONB(s)->>'overtimehours' AS overtime,
        TO_JSONB(s)->>'labourcostcad' AS labour
    FROM public.clean_staff_shifts s
),

converted AS (
    SELECT
        CASE WHEN TRIM(worked) ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN worked::NUMERIC END AS worked_hours,

        CASE WHEN TRIM(overtime) ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN overtime::NUMERIC END AS overtime_hours,

        CASE WHEN TRIM(labour) ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN labour::NUMERIC END AS labour_cost
    FROM source_data
)

SELECT
    ROUND(SUM(labour_cost), 2) AS total_labour_cost_cad,
    ROUND(AVG(labour_cost), 2) AS average_labour_cost_cad,
    ROUND(MIN(labour_cost), 2) AS minimum_labour_cost_cad,
    ROUND(MAX(labour_cost), 2) AS maximum_labour_cost_cad,
    ROUND(SUM(worked_hours), 2) AS total_worked_hours,
    ROUND(SUM(overtime_hours), 2) AS total_overtime_hours
FROM converted;



WITH source_data AS (
    SELECT
        shiftdate,
        employeeid,
        TO_JSONB(s)->>'workedhours' AS worked,
        TO_JSONB(s)->>'overtimehours' AS overtime,
        TO_JSONB(s)->>'labourcostcad' AS labour
    FROM public.clean_staff_shifts s
),

converted AS (
    SELECT
        TO_DATE(shiftdate, 'YYYY-MM-DD') AS shift_date,
        employeeid,

        CASE WHEN TRIM(worked) ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN worked::NUMERIC END AS worked_hours,

        CASE WHEN TRIM(overtime) ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN overtime::NUMERIC END AS overtime_hours,

        CASE WHEN TRIM(labour) ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN labour::NUMERIC END AS labour_cost
    FROM source_data
)

SELECT
    DATE_TRUNC('month', shift_date)::DATE AS month,
    COUNT(*) AS total_shifts,
    COUNT(DISTINCT employeeid) AS employees_worked,
    ROUND(SUM(worked_hours), 2) AS total_worked_hours,
    ROUND(SUM(overtime_hours), 2) AS total_overtime_hours,
    ROUND(SUM(labour_cost), 2) AS total_labour_cost_cad

FROM converted
GROUP BY DATE_TRUNC('month', shift_date)
ORDER BY month;



SELECT
    table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;



SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE employeeid IS NULL
           OR TRIM(employeeid) = ''
    ) AS missing_employee_ids,

    COUNT(*) FILTER (
        WHERE storeid IS NULL
           OR TRIM(storeid) = ''
    ) AS missing_store_ids,

    COUNT(DISTINCT employeeid) AS distinct_employees,

    COUNT(DISTINCT storeid) AS distinct_stores

FROM public.clean_staff_shifts;



SELECT
    shiftid,
    COUNT(*) AS occurrences
FROM public.clean_staff_shifts
GROUP BY shiftid
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;



SELECT
    storeid,
    COUNT(*) AS total_shifts,
    COUNT(DISTINCT employeeid) AS unique_employees
FROM public.clean_staff_shifts
GROUP BY storeid
ORDER BY total_shifts DESC;



SELECT
    table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;



SELECT
    table_name,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND (
      table_name ILIKE '%employee%'
      OR table_name ILIKE '%staff%'
      OR table_name ILIKE '%store%'
  )
ORDER BY table_name, ordinal_position;



SELECT DISTINCT
    table_name
FROM information_schema.columns
WHERE table_schema = 'public'
  AND (
      column_name ILIKE '%employee%'
      OR column_name ILIKE '%store%'
  )
ORDER BY table_name;



SELECT
    table_name,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND column_name IN (
      'employeeid',
      'storeid',
      'shiftid'
  )
ORDER BY table_name, column_name;


SELECT
    COUNT(*) AS total_shift_records,
    COUNT(DISTINCT employeeid) AS unique_employees,
    COUNT(DISTINCT storeid) AS unique_stores,
    COUNT(DISTINCT shiftdate) AS working_dates
FROM public.clean_staff_shifts;



SELECT
    employeeid,
    COUNT(*) AS total_shifts,
    COUNT(DISTINCT storeid) AS stores_worked,
    COUNT(DISTINCT shiftdate) AS days_worked
FROM public.clean_staff_shifts
GROUP BY employeeid
ORDER BY total_shifts DESC
LIMIT 20;





SELECT
    storeid,
    COUNT(DISTINCT employeeid) AS unique_employees,
    COUNT(*) AS total_shifts
FROM public.clean_staff_shifts
GROUP BY storeid
ORDER BY unique_employees DESC;



SELECT
    TO_DATE(shiftdate, 'YYYY-MM-DD')::DATE AS shift_date,
    COUNT(DISTINCT employeeid) AS employees_worked,
    COUNT(*) AS total_shifts
FROM public.clean_staff_shifts
GROUP BY TO_DATE(shiftdate, 'YYYY-MM-DD')
ORDER BY shift_date;




SELECT
    table_name,
    ordinal_position,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
      'raw_employees',
      'raw_stores'
  )
ORDER BY table_name, ordinal_position;



SELECT
    COUNT(*) AS total_employee_records,
    COUNT(DISTINCT TO_JSONB(e)->>'employeeid')
        AS distinct_employee_ids,
    COUNT(*) FILTER (
        WHERE TO_JSONB(e)->>'employeeid' IS NULL
           OR TRIM(TO_JSONB(e)->>'employeeid') = ''
    ) AS missing_employee_ids
FROM public.raw_employees e;



SELECT
    COUNT(*) AS total_store_records,
    COUNT(DISTINCT TO_JSONB(s)->>'storeid')
        AS distinct_store_ids,
    COUNT(*) FILTER (
        WHERE TO_JSONB(s)->>'storeid' IS NULL
           OR TRIM(TO_JSONB(s)->>'storeid') = ''
    ) AS missing_store_ids
FROM public.raw_stores s;



SELECT
    c.employeeid,
    COUNT(*) AS affected_shift_records
FROM public.clean_staff_shifts c
LEFT JOIN public.raw_employees e
    ON TRIM(c.employeeid) =
       TRIM(TO_JSONB(e)->>'employeeid')
WHERE e IS NULL
GROUP BY c.employeeid
ORDER BY affected_shift_records DESC;



SELECT
    c.storeid,
    COUNT(*) AS affected_shift_records
FROM public.clean_staff_shifts c
LEFT JOIN public.raw_stores s
    ON TRIM(c.storeid) =
       TRIM(TO_JSONB(s)->>'storeid')
WHERE s IS NULL
GROUP BY c.storeid
ORDER BY affected_shift_records DESC;



SELECT
    c.employeeid,
    COUNT(*) AS affected_shift_records
FROM public.clean_staff_shifts c
LEFT JOIN public.raw_employees e
    ON TRIM(c.employeeid) =
       TRIM(TO_JSONB(e)->>'employeeid')
WHERE e.employeeid IS NULL
GROUP BY c.employeeid
ORDER BY affected_shift_records DESC;



SELECT
    COUNT(*) AS total_shift_records,

    COUNT(*) FILTER (
        WHERE EXISTS (
            SELECT 1
            FROM public.raw_employees e
            WHERE TRIM(TO_JSONB(e)->>'employeeid')
                  = TRIM(c.employeeid)
        )
    ) AS matched_employee_records,

    COUNT(*) FILTER (
        WHERE NOT EXISTS (
            SELECT 1
            FROM public.raw_employees e
            WHERE TRIM(TO_JSONB(e)->>'employeeid')
                  = TRIM(c.employeeid)
        )
    ) AS unmatched_employee_records,

    COUNT(*) FILTER (
        WHERE EXISTS (
            SELECT 1
            FROM public.raw_stores s
            WHERE TRIM(TO_JSONB(s)->>'storeid')
                  = TRIM(c.storeid)
        )
    ) AS matched_store_records,

    COUNT(*) FILTER (
        WHERE NOT EXISTS (
            SELECT 1
            FROM public.raw_stores s
            WHERE TRIM(TO_JSONB(s)->>'storeid')
                  = TRIM(c.storeid)
        )
    ) AS unmatched_store_records

FROM public.clean_staff_shifts c;



WITH converted AS (
    SELECT
        storeid,

        CASE
            WHEN TRIM(TO_JSONB(s)->>'workedhours')
                 ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN (TO_JSONB(s)->>'workedhours')::NUMERIC
        END AS worked_hours,

        CASE
            WHEN TRIM(TO_JSONB(s)->>'overtimehours')
                 ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN (TO_JSONB(s)->>'overtimehours')::NUMERIC
        END AS overtime_hours,

        CASE
            WHEN TRIM(TO_JSONB(s)->>'labourcostcad')
                 ~ '^-?[0-9]+(\.[0-9]+)?$'
            THEN (TO_JSONB(s)->>'labourcostcad')::NUMERIC
        END AS labour_cost

    FROM public.clean_staff_shifts s
)

SELECT
    storeid,
    COUNT(*) AS total_shifts,
    ROUND(SUM(worked_hours), 2) AS total_worked_hours,
    ROUND(SUM(overtime_hours), 2) AS total_overtime_hours,
    ROUND(SUM(labour_cost), 2) AS total_labour_cost_cad,
    ROUND(AVG(labour_cost), 2) AS average_labour_cost_per_shift

FROM converted
GROUP BY storeid
ORDER BY total_labour_cost_cad DESC;



SELECT
    ordinal_position,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'raw_employees'
ORDER BY ordinal_position;

SELECT
    COUNT(*) AS total_shift_records,

    COUNT(DISTINCT employeeid) AS unique_employees,

    COUNT(DISTINCT storeid) AS unique_stores,

    COUNT(*) FILTER (
        WHERE NOT EXISTS (
            SELECT 1
            FROM public.raw_employees e
            WHERE TRIM(TO_JSONB(e)->>'employeeid')
                  = TRIM(c.employeeid)
        )
    ) AS unmatched_employee_records,

    COUNT(*) FILTER (
        WHERE NOT EXISTS (
            SELECT 1
            FROM public.raw_stores s
            WHERE TRIM(TO_JSONB(s)->>'storeid')
                  = TRIM(c.storeid)
        )
    ) AS unmatched_store_records

FROM public.clean_staff_shifts c;



SELECT
    COUNT(*) AS total_shift_records,
    COUNT(DISTINCT employeeid) AS unique_employees,
    COUNT(DISTINCT storeid) AS unique_stores,
    COUNT(DISTINCT shiftdate) AS distinct_shift_dates
FROM public.clean_staff_shifts;


SELECT
    ordinal_position,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'raw_employees'
ORDER BY ordinal_position;

SELECT
    STRING_AGG(
        ordinal_position || '. ' || column_name || ' (' || data_type || ')',
        E'\n'
        ORDER BY ordinal_position
    ) AS employee_columns
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'raw_employees';

  SELECT
    ordinal_position,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'raw_employees'
ORDER BY ordinal_position;

SELECT
    COUNT(*) AS total_employee_records,
    COUNT(DISTINCT employeeid) AS unique_employees,

    COUNT(*) FILTER (
        WHERE employeeid IS NULL OR TRIM(employeeid) = ''
    ) AS missing_employee_ids,

    COUNT(*) FILTER (
        WHERE storeid IS NULL OR TRIM(storeid) = ''
    ) AS missing_store_ids,

    COUNT(*) FILTER (
        WHERE department IS NULL OR TRIM(department) = ''
    ) AS missing_departments,

    COUNT(*) FILTER (
        WHERE jobtitle IS NULL OR TRIM(jobtitle) = ''
    ) AS missing_job_titles,

    COUNT(*) FILTER (
        WHERE gender IS NULL OR TRIM(gender) = ''
    ) AS missing_gender,

    COUNT(*) FILTER (
        WHERE ageyears IS NULL
    ) AS missing_age,

    COUNT(*) FILTER (
        WHERE lengthofserviceyears IS NULL
    ) AS missing_tenure,

    COUNT(*) FILTER (
        WHERE hourlyratecad IS NULL
    ) AS missing_hourly_rates

FROM public.raw_employees;

SELECT
    storeid,
    COUNT(DISTINCT employeeid) AS total_employees,
    ROUND(
        COUNT(DISTINCT employeeid) * 100.0 /
        SUM(COUNT(DISTINCT employeeid)) OVER (),
        2
    ) AS percentage_of_workforce
FROM public.raw_employees
GROUP BY storeid
ORDER BY total_employees DESC;

SELECT
    department,
    COUNT(DISTINCT employeeid) AS total_employees,
    ROUND(
        COUNT(DISTINCT employeeid) * 100.0 /
        SUM(COUNT(DISTINCT employeeid)) OVER (),
        2
    ) AS workforce_percentage
FROM public.raw_employees
GROUP BY department
ORDER BY total_employees DESC;

SELECT
    employmenttype,
    COUNT(DISTINCT employeeid) AS total_employees,
    ROUND(
        COUNT(DISTINCT employeeid) * 100.0 /
        SUM(COUNT(DISTINCT employeeid)) OVER (),
        2
    ) AS workforce_percentage
FROM public.raw_employees
GROUP BY employmenttype
ORDER BY total_employees DESC;

SELECT
    jobtitle,
    COUNT(DISTINCT employeeid) AS total_employees,
    ROUND(
        COUNT(DISTINCT employeeid) * 100.0 /
        SUM(COUNT(DISTINCT employeeid)) OVER (),
        2
    ) AS workforce_percentage
FROM public.raw_employees
GROUP BY jobtitle
ORDER BY total_employees DESC;

SELECT
    ROUND(AVG(lengthofserviceyears)::numeric, 2)
        AS average_service_years,
    ROUND(MIN(lengthofserviceyears)::numeric, 2)
        AS minimum_service_years,
    ROUND(MAX(lengthofserviceyears)::numeric, 2)
        AS maximum_service_years,
    COUNT(*) AS total_employees
FROM public.raw_employees
WHERE lengthofserviceyears IS NOT NULL;

SELECT
    CASE
        WHEN lengthofserviceyears < 1 THEN 'Less than 1 year'
        WHEN lengthofserviceyears < 3 THEN '1 to less than 3 years'
        WHEN lengthofserviceyears < 5 THEN '3 to less than 5 years'
        WHEN lengthofserviceyears < 10 THEN '5 to less than 10 years'
        ELSE '10 years or more'
    END AS tenure_group,
    COUNT(*) AS total_employees,
    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (),
        2
    ) AS workforce_percentage
FROM public.raw_employees
WHERE lengthofserviceyears IS NOT NULL
GROUP BY 1
ORDER BY MIN(lengthofserviceyears);

SELECT
    e.department,
    COUNT(DISTINCT s.employeeid) AS employees_with_shifts,
    COUNT(*) AS total_shift_records,

    ROUND(SUM(
        CASE WHEN TRIM(s.scheduledhours) ~ '^-?[0-9]+(\.[0-9]+)?$'
        THEN TRIM(s.scheduledhours)::numeric ELSE 0 END
    ), 2) AS total_scheduled_hours,

    ROUND(SUM(
        CASE WHEN TRIM(s.workedhours) ~ '^-?[0-9]+(\.[0-9]+)?$'
        THEN TRIM(s.workedhours)::numeric ELSE 0 END
    ), 2) AS total_worked_hours,

    ROUND(SUM(
        CASE WHEN TRIM(s.overtimehours) ~ '^-?[0-9]+(\.[0-9]+)?$'
        THEN TRIM(s.overtimehours)::numeric ELSE 0 END
    ), 2) AS total_overtime_hours,

    ROUND(SUM(
        CASE WHEN TRIM(s.labourcostcad) ~ '^-?[0-9]+(\.[0-9]+)?$'
        THEN TRIM(s.labourcostcad)::numeric ELSE 0 END
    ), 2) AS total_labour_cost_cad

FROM public.clean_staff_shifts s
JOIN public.raw_employees e
    ON s.employeeid = e.employeeid

GROUP BY e.department
ORDER BY total_labour_cost_cad DESC;

SELECT
    ordinal_position,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'clean_staff_shifts'
ORDER BY ordinal_position;

SELECT
    e.department,
    COUNT(DISTINCT s.employeeid) AS employees_with_shifts,
    COUNT(*) AS total_shift_records,

    ROUND(SUM(s.scheduledhours::numeric), 2)
        AS total_scheduled_hours,

    ROUND(SUM(s.workedhours::numeric), 2)
        AS total_worked_hours,

    ROUND(SUM(s.overtimehours::numeric), 2)
        AS total_overtime_hours,

    ROUND(SUM(s.absenthours::numeric), 2)
        AS total_absence_hours,

    ROUND(SUM(s.labourcostcad::numeric), 2)
        AS total_labour_cost_cad

FROM public.clean_staff_shifts s
JOIN public.raw_employees e
    ON s.employeeid = e.employeeid

GROUP BY e.department
ORDER BY total_labour_cost_cad DESC;

SELECT
    s.storeid,
    COUNT(DISTINCT s.employeeid) AS unique_employees,
    COUNT(*) AS total_shift_records,

    ROUND(SUM(s.scheduledhours::numeric), 2)
        AS scheduled_hours,

    ROUND(SUM(s.workedhours::numeric), 2)
        AS worked_hours,

    ROUND(SUM(s.overtimehours::numeric), 2)
        AS overtime_hours,

    ROUND(SUM(s.absenthours::numeric), 2)
        AS absence_hours,

    ROUND(SUM(s.labourcostcad::numeric), 2)
        AS labour_cost_cad

FROM public.clean_staff_shifts s

GROUP BY s.storeid
ORDER BY labour_cost_cad DESC;

SELECT
    s.storeid,
    COUNT(DISTINCT s.employeeid) AS unique_employees,
    ROUND(SUM(s.scheduledhours::numeric), 2) AS scheduled_hours,
    ROUND(SUM(s.workedhours::numeric), 2) AS worked_hours,
    ROUND(SUM(s.overtimehours::numeric), 2) AS overtime_hours,
    ROUND(SUM(s.absenthours::numeric), 2) AS absence_hours,
    ROUND(SUM(s.labourcostcad::numeric), 2) AS labour_cost_cad
FROM public.clean_staff_shifts s
GROUP BY s.storeid
ORDER BY labour_cost_cad DESC;

SELECT
    gender,
    COUNT(DISTINCT employeeid) AS total_employees,
    ROUND(
        COUNT(DISTINCT employeeid) * 100.0 /
        SUM(COUNT(DISTINCT employeeid)) OVER (),
        2
    ) AS workforce_percentage
FROM public.raw_employees
GROUP BY gender
ORDER BY total_employees DESC;

SELECT
    CASE
        WHEN ageyears < 20 THEN 'Under 20'
        WHEN ageyears BETWEEN 20 AND 29 THEN '20-29'
        WHEN ageyears BETWEEN 30 AND 39 THEN '30-39'
        WHEN ageyears BETWEEN 40 AND 49 THEN '40-49'
        WHEN ageyears BETWEEN 50 AND 59 THEN '50-59'
        WHEN ageyears >= 60 THEN '60 and above'
        ELSE 'Not recorded'
    END AS age_group,

    COUNT(DISTINCT employeeid) AS total_employees,

    ROUND(
        COUNT(DISTINCT employeeid) * 100.0 /
        SUM(COUNT(DISTINCT employeeid)) OVER (),
        2
    ) AS workforce_percentage

FROM public.raw_employees
GROUP BY 1
ORDER BY 1;

WITH employee_hours AS (
    SELECT
        e.employeeid,
        e.ageyears,
        SUM(s.absenthours::numeric) AS absence_hours,
        SUM(s.overtimehours::numeric) AS overtime_hours
    FROM public.raw_employees e
    JOIN public.clean_staff_shifts s
        ON e.employeeid = s.employeeid
    GROUP BY e.employeeid, e.ageyears
)
SELECT
    CASE
        WHEN ageyears < 20 THEN 'Under 20'
        WHEN ageyears BETWEEN 20 AND 29 THEN '20-29'
        WHEN ageyears BETWEEN 30 AND 39 THEN '30-39'
        WHEN ageyears BETWEEN 40 AND 49 THEN '40-49'
        WHEN ageyears BETWEEN 50 AND 59 THEN '50-59'
        WHEN ageyears >= 60 THEN '60 and above'
        ELSE 'Not recorded'
    END AS age_group,

    COUNT(*) AS total_employees,

    ROUND(SUM(absence_hours), 2) AS total_absence_hours,

    ROUND(AVG(absence_hours), 2) AS average_absence_per_employee,

    ROUND(SUM(overtime_hours), 2) AS total_overtime_hours,

    ROUND(AVG(overtime_hours), 2) AS average_overtime_per_employee

FROM employee_hours
GROUP BY 1
ORDER BY 1;



SELECT
    e.department,
    COUNT(DISTINCT e.employeeid) AS total_employees,
    ROUND(SUM(s.scheduledhours::numeric), 2) AS scheduled_hours,
    ROUND(SUM(s.workedhours::numeric), 2) AS worked_hours,
    ROUND(SUM(s.overtimehours::numeric), 2) AS total_overtime_hours,
    ROUND(AVG(s.overtimehours::numeric), 2) AS average_overtime_hours,
    ROUND(SUM(s.absenthours::numeric), 2) AS total_absence_hours,
    ROUND(AVG(s.absenthours::numeric), 2) AS average_absence_hours,
    ROUND(SUM(s.labourcostcad::numeric), 2) AS total_labour_cost_cad
FROM public.clean_staff_shifts s
JOIN public.raw_employees e
    ON s.employeeid = e.employeeid
GROUP BY e.department
ORDER BY total_absence_hours DESC;

-- EMPLOYEE-LEVEL DEPARTMENT WORKFORCE METRICS

SELECT
    e.department,
    COUNT(DISTINCT e.employeeid) AS total_employees,

    ROUND(
        SUM(s.overtimehours::numeric)
        / NULLIF(COUNT(DISTINCT e.employeeid), 0), 2
    ) AS overtime_hours_per_employee,

    ROUND(
        SUM(s.absenthours::numeric)
        / NULLIF(COUNT(DISTINCT e.employeeid), 0), 2
    ) AS absence_hours_per_employee,

    ROUND(
        SUM(s.workedhours::numeric)
        / NULLIF(COUNT(DISTINCT e.employeeid), 0), 2
    ) AS worked_hours_per_employee

FROM public.clean_staff_shifts s
JOIN public.raw_employees e
    ON s.employeeid = e.employeeid
GROUP BY e.department
ORDER BY absence_hours_per_employee DESC;

-- INSPECT SALES TABLE STRUCTURES

SELECT
    table_name,
    ordinal_position,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
      'raw_products',
      'stg_sales_transactions',
      'stg_sales_line_items'
  )
ORDER BY table_name, ordinal_position;


SELECT
    table_name,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
      'raw_products',
      'stg_sales_transactions',
      'stg_sales_line_items'
  )
ORDER BY
    table_name,
    ordinal_position;

    SELECT
    COUNT(*) AS total_rows,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(quantity), '') IS NULL
    ) AS missing_quantity,

    COUNT(*) FILTER (
        WHERE TRIM(quantity) !~ '^-?[0-9]+(\.[0-9]+)?$'
          AND NULLIF(TRIM(quantity), '') IS NOT NULL
    ) AS invalid_quantity,

    COUNT(*) FILTER (
        WHERE TRIM(unitpricecad) !~ '^[0-9]+(\.[0-9]+)?$'
          AND NULLIF(TRIM(unitpricecad), '') IS NOT NULL
    ) AS invalid_unit_price,

    COUNT(*) FILTER (
        WHERE TRIM(discountamountcad) !~ '^[0-9]+(\.[0-9]+)?$'
          AND NULLIF(TRIM(discountamountcad), '') IS NOT NULL
    ) AS invalid_discount,

    COUNT(*) FILTER (
        WHERE TRIM(unitcostatsalecad) !~ '^[0-9]+(\.[0-9]+)?$'
          AND NULLIF(TRIM(unitcostatsalecad), '') IS NOT NULL
    ) AS invalid_unit_cost

FROM public.stg_sales_line_items;


SELECT
    'quantity' AS field_name,
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(quantity), '') IS NULL
    ) AS missing_values,
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(quantity), '') IS NOT NULL
          AND TRIM(quantity) !~ '^-?[0-9]+(\.[0-9]+)?$'
    ) AS invalid_values
FROM public.stg_sales_line_items

UNION ALL

SELECT
    'unitpricecad',
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(unitpricecad), '') IS NULL
    ),
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(unitpricecad), '') IS NOT NULL
          AND TRIM(unitpricecad) !~ '^[0-9]+(\.[0-9]+)?$'
    )
FROM public.stg_sales_line_items

UNION ALL

SELECT
    'discountamountcad',
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(discountamountcad), '') IS NULL
    ),
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(discountamountcad), '') IS NOT NULL
          AND TRIM(discountamountcad) !~ '^[0-9]+(\.[0-9]+)?$'
    )
FROM public.stg_sales_line_items

UNION ALL

SELECT
    'unitcostatsalecad',
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(unitcostatsalecad), '') IS NULL
    ),
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(unitcostatsalecad), '') IS NOT NULL
          AND TRIM(unitcostatsalecad) !~ '^[0-9]+(\.[0-9]+)?$'
    )
FROM public.stg_sales_line_items;


SELECT
    discountamountcad,
    COUNT(*) AS occurrences
FROM public.stg_sales_line_items
WHERE NULLIF(TRIM(discountamountcad), '') IS NOT NULL
  AND TRIM(discountamountcad) !~ '^-?[0-9]+(\.[0-9]+)?$'
GROUP BY discountamountcad
ORDER BY occurrences DESC
LIMIT 20;


SELECT
    CASE
        WHEN discountamountcad::numeric < 0 THEN 'Negative'
        WHEN discountamountcad::numeric = 0 THEN 'Zero'
        ELSE 'Positive'
    END AS discount_category,
    COUNT(*) AS total_records,
    ROUND(
        SUM(discountamountcad::numeric),
        2
    ) AS total_discount_cad,
    ROUND(
        MIN(discountamountcad::numeric),
        2
    ) AS minimum_discount,
    ROUND(
        MAX(discountamountcad::numeric),
        2
    ) AS maximum_discount
FROM public.stg_sales_line_items
GROUP BY 1
ORDER BY 1;


SELECT
    t.transactiontype,
    CASE
        WHEN l.discountamountcad::numeric < 0
            THEN 'Negative'
        WHEN l.discountamountcad::numeric = 0
            THEN 'Zero'
        ELSE 'Positive'
    END AS discount_category,

    COUNT(*) AS total_records,

    ROUND(
        SUM(l.discountamountcad::numeric),
        2
    ) AS total_discount_cad

FROM public.stg_sales_line_items l

JOIN public.stg_sales_transactions t
    ON l.transactionid = t.transactionid

GROUP BY
    t.transactiontype,
    discount_category

ORDER BY
    t.transactiontype,
    discount_category;


    SELECT
    t.transactiontype,

    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE l.quantity::numeric < 0
    ) AS negative_quantity_records,

    COUNT(*) FILTER (
        WHERE l.quantity::numeric >= 0
    ) AS nonnegative_quantity_records,

    COUNT(*) FILTER (
        WHERE l.discountamountcad::numeric < 0
    ) AS negative_discount_records,

    COUNT(*) FILTER (
        WHERE l.originalsaleslineid IS NULL
           OR TRIM(l.originalsaleslineid) = ''
    ) AS missing_original_line_reference

FROM public.stg_sales_line_items l

JOIN public.stg_sales_transactions t
    ON l.transactionid = t.transactionid

GROUP BY t.transactiontype
ORDER BY t.transactiontype;


SELECT
    COUNT(*) AS total_return_lines,

    COUNT(*) FILTER (
        WHERE original_line.saleslineid IS NOT NULL
    ) AS matched_original_lines,

    COUNT(*) FILTER (
        WHERE original_line.saleslineid IS NULL
    ) AS unmatched_original_lines,

    COUNT(*) FILTER (
        WHERE original_tx.transactiontype = 'Sale'
    ) AS references_to_sales,

    COUNT(*) FILTER (
        WHERE original_line.saleslineid IS NOT NULL
          AND original_tx.transactiontype <> 'Sale'
    ) AS references_to_non_sales

FROM public.stg_sales_line_items r

JOIN public.stg_sales_transactions rt
    ON r.transactionid = rt.transactionid

LEFT JOIN public.stg_sales_line_items original_line
    ON r.originalsaleslineid = original_line.saleslineid

LEFT JOIN public.stg_sales_transactions original_tx
    ON original_line.transactionid = original_tx.transactionid

WHERE rt.transactiontype = 'Return';

SELECT
    table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND (
      table_name ILIKE '%sales%'
      OR table_name ILIKE '%product%'
  )
ORDER BY table_name;

SELECT
    transactionid,
    COUNT(*) AS occurrences,
    COUNT(DISTINCT TO_JSONB(t)) AS distinct_row_versions,
    JSONB_AGG(TO_JSONB(t)) AS transaction_details
FROM public.stg_sales_transactions t
WHERE transactionid IN (
    'TX00000071',
    'TX00000411',
    'TX00001501',
    'TX00003001'
)
GROUP BY transactionid
ORDER BY transactionid;

CREATE OR REPLACE VIEW public.vw_sales_transactions_clean AS
SELECT DISTINCT *
FROM public.stg_sales_transactions;

SELECT
    (SELECT COUNT(*)
     FROM public.stg_sales_transactions) AS original_rows,

    (SELECT COUNT(*)
     FROM public.vw_sales_transactions_clean) AS clean_rows,

    (SELECT COUNT(*)
     FROM public.stg_sales_transactions)
    -
    (SELECT COUNT(*)
     FROM public.vw_sales_transactions_clean) AS duplicate_rows_removed;

     SELECT
    transactionid,
    COUNT(*) AS occurrences
FROM public.vw_sales_transactions_clean
GROUP BY transactionid
HAVING COUNT(*) > 1;

SELECT
    transactionid,
    storeid,
    transactiondatetime,
    transactiontype,
    originaltransactionid
FROM public.vw_sales_transactions_clean
WHERE transactiondatetime = 'invalid_timestamp'
   OR transactiondatetime IS NULL
   OR TRIM(transactiondatetime) = '';

   SELECT
    transactionid,
    transactiondatetime
FROM public.vw_sales_transactions_clean
WHERE transactiondatetime <> 'invalid_timestamp'
  AND transactiondatetime IS NOT NULL
  AND TRIM(transactiondatetime) <> ''
ORDER BY transactionid
LIMIT 10;

CREATE OR REPLACE VIEW public.vw_sales_transactions_dated AS
SELECT
    transactionid,
    storeid,
    transactiondatetime::timestamp AS transaction_datetime,
    transactiontype,
    originaltransactionid
FROM public.vw_sales_transactions_clean
WHERE transactiondatetime <> 'invalid_timestamp'
  AND transactiondatetime IS NOT NULL
  AND TRIM(transactiondatetime) <> '';

  SELECT
    COUNT(*) AS valid_transactions,
    COUNT(*) FILTER (
        WHERE transactiontype = 'Sale'
    ) AS valid_sales,
    COUNT(*) FILTER (
        WHERE transactiontype = 'Return'
    ) AS valid_returns,
    MIN(transaction_datetime) AS earliest_transaction,
    MAX(transaction_datetime) AS latest_transaction
FROM public.vw_sales_transactions_dated;


CREATE OR REPLACE VIEW public.vw_sales_fact AS
SELECT
    li.saleslineid,
    li.transactionid,
    tx.transaction_datetime,
    tx.storeid,
    tx.transactiontype,

    li.productid,
    p.productname,
    p.category,

    li.quantity::numeric AS quantity,
    li.unitpricecad::numeric AS unit_price_cad,
    li.discountamountcad::numeric AS discount_amount_cad,
    li.unitcostatsalecad::numeric AS unit_cost_at_sale_cad,

    (li.quantity::numeric * li.unitpricecad::numeric)
        AS gross_sales_cad,

    li.discountamountcad::numeric
        AS discount_cad,

    (
        li.quantity::numeric * li.unitpricecad::numeric
        - li.discountamountcad::numeric
    ) AS net_sales_cad,

    (
        li.quantity::numeric * li.unitcostatsalecad::numeric
    ) AS total_cost_cad,

    (
        li.quantity::numeric * li.unitpricecad::numeric
        - li.discountamountcad::numeric
        - li.quantity::numeric * li.unitcostatsalecad::numeric
    ) AS gross_profit_cad,

    li.originalsaleslineid,

    CASE
        WHEN p.productid IS NULL THEN 'Unknown product'
        ELSE 'Matched product'
    END AS product_match_status

FROM public.stg_sales_line_items li

INNER JOIN public.vw_sales_transactions_dated tx
    ON li.transactionid = tx.transactionid

LEFT JOIN public.raw_products p
    ON li.productid = p.productid;


    SELECT
    COUNT(*) AS total_sales_lines,

    COUNT(*) FILTER (
        WHERE transactiontype = 'Sale'
    ) AS sale_lines,

    COUNT(*) FILTER (
        WHERE transactiontype = 'Return'
    ) AS return_lines,

    COUNT(*) FILTER (
        WHERE product_match_status = 'Unknown product'
    ) AS unmatched_product_lines,

    ROUND(SUM(net_sales_cad), 2) AS total_net_sales_cad,

    ROUND(SUM(total_cost_cad), 2) AS total_cost_cad,

    ROUND(SUM(gross_profit_cad), 2) AS total_gross_profit_cad

FROM public.vw_sales_fact;


SELECT
    productid,
    COUNT(*) AS affected_lines,
    SUM(quantity) AS total_quantity
FROM public.vw_sales_fact
WHERE product_match_status = 'Unknown product'
GROUP BY productid;

SELECT
    li.saleslineid,
    li.transactionid,
    li.productid,
    li.quantity,
    tx.transactiontype,
    tx.transactiondatetime
FROM public.stg_sales_line_items li
LEFT JOIN public.vw_sales_transactions_dated tx
    ON li.transactionid = tx.transactionid
WHERE tx.transactionid IS NULL
ORDER BY li.transactionid, li.saleslineid;

SELECT
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'vw_sales_transactions_dated'
ORDER BY ordinal_position;

SELECT
    li.saleslineid,
    li.transactionid,
    li.productid,
    li.quantity,
    tx.transactiontype,
    tx.transaction_datetime
FROM public.stg_sales_line_items li
LEFT JOIN public.vw_sales_transactions_dated tx
    ON li.transactionid = tx.transactionid
WHERE tx.transactionid IS NULL
ORDER BY li.transactionid, li.saleslineid;

SELECT
    (SELECT COUNT(*)
     FROM public.stg_sales_line_items) AS staging_rows,

    (SELECT COUNT(*)
     FROM public.vw_sales_fact) AS fact_rows,

    (SELECT COUNT(*)
     FROM public.stg_sales_line_items li
     LEFT JOIN public.vw_sales_fact f
       ON li.saleslineid = f.saleslineid
     WHERE f.saleslineid IS NULL) AS excluded_rows;

     SELECT
    COUNT(*) AS excluded_line_count,

    SUM(quantity::numeric) AS excluded_quantity,

    ROUND(
        SUM(quantity::numeric * unitpricecad::numeric),
        2
    ) AS excluded_gross_value_cad,

    ROUND(
        SUM(discountamountcad::numeric),
        2
    ) AS excluded_discount_cad,

    ROUND(
        SUM(
            quantity::numeric
            * unitcostatsalecad::numeric
        ),
        2
    ) AS excluded_cost_cad

FROM public.stg_sales_line_items
WHERE transactionid IN (
    'TX00000251',
    'TX00000901'
);


SELECT
    transactionid,
    storeid,
    transactiondatetime,
    transactiontype,
    originaltransactionid
FROM public.stg_sales_transactions
WHERE transactionid IN (
    'TX00000251',
    'TX00000901'
);


SELECT
    li.saleslineid,
    li.transactionid,
    tx.storeid,
    tx.transactiondatetime,
    tx.transactiontype,
    li.productid,
    li.quantity,
    li.unitpricecad,
    li.discountamountcad,
    li.unitcostatsalecad,

    ROUND(
        li.quantity::numeric * li.unitpricecad::numeric,
        2
    ) AS gross_sales_cad,

    ROUND(
        (
            li.quantity::numeric * li.unitpricecad::numeric
        )
        - li.discountamountcad::numeric,
        2
    ) AS net_sales_cad,

    ROUND(
        li.quantity::numeric * li.unitcostatsalecad::numeric,
        2
    ) AS cost_cad

FROM public.stg_sales_line_items li

JOIN public.stg_sales_transactions tx
    ON li.transactionid = tx.transactionid

WHERE li.transactionid IN (
    'TX00000251',
    'TX00000901'
)

ORDER BY
    li.transactionid,
    li.saleslineid;

    SELECT
    transactiontype,
    COUNT(*) AS total_lines,
    SUM(quantity) AS total_quantity,

    ROUND(SUM(gross_sales_cad), 2)
        AS gross_sales_cad,

    ROUND(SUM(discountamountcad), 2)
        AS total_discount_cad,

    ROUND(SUM(net_sales_cad), 2)
        AS net_sales_cad,

    ROUND(SUM(unitcostatsalecad * quantity), 2)
        AS total_cost_cad,

    ROUND(SUM(gross_profit_cad), 2)
        AS gross_profit_cad

FROM public.vw_sales_fact

GROUP BY transactiontype

ORDER BY transactiontype;


SELECT
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'vw_sales_fact'
ORDER BY ordinal_position;

SELECT
    transactiontype,

    COUNT(*) AS total_lines,

    SUM(quantity) AS total_quantity,

    ROUND(SUM(gross_sales_cad), 2)
        AS gross_sales_cad,

    ROUND(SUM(discount_cad), 2)
        AS total_discount_cad,

    ROUND(SUM(net_sales_cad), 2)
        AS net_sales_cad,

    ROUND(SUM(total_cost_cad), 2)
        AS total_cost_cad,

    ROUND(SUM(gross_profit_cad), 2)
        AS gross_profit_cad

FROM public.vw_sales_fact

GROUP BY transactiontype

ORDER BY transactiontype;

SELECT
    productid,
    productname,
    category,

    COUNT(*) AS sales_lines,

    SUM(quantity) AS net_quantity,

    ROUND(SUM(net_sales_cad), 2)
        AS net_sales_cad,

    ROUND(SUM(total_cost_cad), 2)
        AS total_cost_cad,

    ROUND(SUM(gross_profit_cad), 2)
        AS gross_profit_cad,

    ROUND(
        100.0 * SUM(gross_profit_cad)
        / NULLIF(SUM(net_sales_cad), 0),
        2
    ) AS gross_margin_percent

FROM public.vw_sales_fact

WHERE product_match_status <> 'Unknown product'

GROUP BY
    productid,
    productname,
    category

ORDER BY
    net_sales_cad DESC

LIMIT 20;


SELECT
    UPPER(TRIM(category)) AS category,

    COUNT(DISTINCT productid) AS products,

    COUNT(*) AS sales_lines,

    ROUND(SUM(quantity), 0) AS net_quantity,

    ROUND(SUM(net_sales_cad), 2)
        AS net_sales_cad,

    ROUND(SUM(total_cost_cad), 2)
        AS total_cost_cad,

    ROUND(SUM(gross_profit_cad), 2)
        AS gross_profit_cad,

    ROUND(
        100.0 * SUM(gross_profit_cad)
        / NULLIF(SUM(net_sales_cad), 0),
        2
    ) AS gross_margin_percent

FROM public.vw_sales_fact

WHERE product_match_status <> 'Unknown product'

GROUP BY UPPER(TRIM(category))

ORDER BY net_sales_cad DESC;

SELECT
    storeid,

    COUNT(DISTINCT transactionid)
        AS total_transactions,

    COUNT(*) AS sales_lines,

    ROUND(SUM(quantity), 0)
        AS net_quantity,

    ROUND(SUM(net_sales_cad), 2)
        AS net_sales_cad,

    ROUND(SUM(total_cost_cad), 2)
        AS total_cost_cad,

    ROUND(SUM(gross_profit_cad), 2)
        AS gross_profit_cad,

    ROUND(
        100.0 * SUM(gross_profit_cad)
        / NULLIF(SUM(net_sales_cad), 0),
        2
    ) AS gross_margin_percent

FROM public.vw_sales_fact

GROUP BY storeid

ORDER BY net_sales_cad DESC;


SELECT
    DATE_TRUNC('month', transaction_datetime)::DATE
        AS sales_month,

    COUNT(DISTINCT transactionid)
        AS total_transactions,

    ROUND(SUM(net_sales_cad), 2)
        AS net_sales_cad,

    ROUND(SUM(gross_profit_cad), 2)
        AS gross_profit_cad,

    ROUND(
        100.0 * SUM(gross_profit_cad)
        / NULLIF(SUM(net_sales_cad), 0),
        2
    ) AS gross_margin_percent

FROM public.vw_sales_fact

WHERE transaction_datetime IS NOT NULL

GROUP BY DATE_TRUNC('month', transaction_datetime)

ORDER BY sales_month;

SELECT
    table_name,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND (
      table_name ILIKE '%employee%'
      OR table_name ILIKE '%staff%'
      OR table_name ILIKE '%shift%'
      OR table_name ILIKE '%footfall%'
      OR table_name ILIKE '%store%'
  )
ORDER BY table_name, ordinal_position;

SELECT DISTINCT
    table_name
FROM information_schema.columns
WHERE table_schema = 'public'
  AND (
      table_name ILIKE '%employee%'
      OR table_name ILIKE '%staff%'
      OR table_name ILIKE '%shift%'
      OR table_name ILIKE '%footfall%'
      OR table_name ILIKE '%store%'
  )
ORDER BY table_name;

SELECT
    table_name,
    STRING_AGG(
        column_name || ' (' || data_type || ')',
        ', ' ORDER BY ordinal_position
    ) AS columns
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
      'raw_employees',
      'raw_stores',
      'stg_staff_shifts',
      'clean_staff_shifts'
  )
GROUP BY table_name
ORDER BY table_name;

SELECT
    table_name,
    ordinal_position,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
      'raw_employees',
      'raw_stores',
      'stg_staff_shifts',
      'clean_staff_shifts'
  )
ORDER BY table_name, ordinal_position;



-- MEGA SUPERMART: WORKFORCE DATA QUALITY CHECKS

-- 1. Employee record overview
SELECT
    COUNT(*) AS total_employee_records,
    COUNT(DISTINCT employeeid) AS unique_employee_ids,
    COUNT(*) FILTER (
        WHERE employeeid IS NULL OR TRIM(employeeid) = ''
    ) AS missing_employee_ids,
    COUNT(*) FILTER (
        WHERE storeid IS NULL OR TRIM(storeid) = ''
    ) AS missing_store_ids
FROM public.raw_employees;

-- 2. Duplicate employee IDs
SELECT
    employeeid,
    COUNT(*) AS occurrences
FROM public.raw_employees
GROUP BY employeeid
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;

-- 3. Store record overview
SELECT
    COUNT(*) AS total_stores,
    COUNT(DISTINCT storeid) AS unique_store_ids,
    COUNT(*) FILTER (
        WHERE storename IS NULL OR TRIM(storename) = ''
    ) AS missing_store_names
FROM public.raw_stores;

-- 4. Shift record overview
SELECT
    COUNT(*) AS total_shift_records,
    COUNT(DISTINCT shiftid) AS unique_shift_ids,
    COUNT(*) FILTER (
        WHERE employeeid IS NULL OR TRIM(employeeid) = ''
    ) AS missing_employee_ids,
    COUNT(*) FILTER (
        WHERE storeid IS NULL OR TRIM(storeid) = ''
    ) AS missing_store_ids
FROM public.stg_staff_shifts;

-- 5. Shifts linked to unknown employees
SELECT
    COUNT(*) AS unmatched_employee_shifts
FROM public.stg_staff_shifts sh
LEFT JOIN public.raw_employees e
    ON sh.employeeid = e.employeeid
WHERE e.employeeid IS NULL;

-- 6. Shifts linked to unknown stores
SELECT
    COUNT(*) AS unmatched_store_shifts
FROM public.stg_staff_shifts sh
LEFT JOIN public.raw_stores s
    ON sh.storeid = s.storeid
WHERE s.storeid IS NULL;

-- 7. Invalid shift dates
SELECT
    COUNT(*) AS invalid_shift_dates
FROM public.stg_staff_shifts
WHERE shiftdate IS NOT NULL
  AND TRIM(shiftdate) <> ''
  AND NOT pg_input_is_valid(TRIM(shiftdate), 'date');


SELECT
    COUNT(*) AS total_staging_shifts,
    COUNT(DISTINCT shiftid) AS unique_shift_ids,
    COUNT(*) - COUNT(DISTINCT shiftid) AS duplicate_excess_rows
FROM public.stg_staff_shifts;

SELECT
    occurrences,
    COUNT(*) AS number_of_shift_ids
FROM (
    SELECT
        shiftid,
        COUNT(*) AS occurrences
    FROM public.stg_staff_shifts
    GROUP BY shiftid
) AS duplicates
GROUP BY occurrences
ORDER BY occurrences;

SELECT
    COUNT(*) AS duplicated_shift_ids,
    COUNT(*) FILTER (
        WHERE distinct_versions = 1
    ) AS identical_duplicate_ids,
    COUNT(*) FILTER (
        WHERE distinct_versions > 1
    ) AS conflicting_duplicate_ids
FROM (
    SELECT
        shiftid,
        COUNT(*) AS occurrences,
        COUNT(DISTINCT ROW(
            employeeid,
            storeid,
            shiftdate,
            starttime,
            endtime,
            scheduledhours,
            workedhours,
            absenthours,
            overtimehours,
            labourcostcad
        )) AS distinct_versions
    FROM public.stg_staff_shifts
    GROUP BY shiftid
    HAVING COUNT(*) > 1
) AS check_duplicates;

SELECT
    COUNT(*) AS total_clean_shifts,
    COUNT(DISTINCT shiftid) AS unique_shift_ids,
    COUNT(*) - COUNT(DISTINCT shiftid) AS remaining_duplicates
FROM public.clean_staff_shifts;

SELECT
    COUNT(*) FILTER (
        WHERE e.employeeid IS NULL
    ) AS unmatched_employees,
    COUNT(*) FILTER (
        WHERE s.storeid IS NULL
    ) AS unmatched_stores
FROM public.clean_staff_shifts sh
LEFT JOIN public.raw_employees e
    ON sh.employeeid = e.employeeid
LEFT JOIN public.raw_stores s
    ON sh.storeid = s.storeid;


    SELECT
    COUNT(*) AS total_employees,

    COUNT(*) FILTER (
        WHERE storeid IS NULL OR TRIM(storeid) = ''
    ) AS missing_store,

    COUNT(*) FILTER (
        WHERE department IS NULL OR TRIM(department) = ''
    ) AS missing_department,

    COUNT(*) FILTER (
        WHERE jobtitle IS NULL OR TRIM(jobtitle) = ''
    ) AS missing_jobtitle,

    COUNT(*) FILTER (
        WHERE employmenttype IS NULL
           OR TRIM(employmenttype) = ''
    ) AS missing_employment_type,

    COUNT(*) FILTER (
        WHERE ageyears < 0 OR ageyears > 100
    ) AS invalid_age,

    COUNT(*) FILTER (
        WHERE lengthofserviceyears < 0
    ) AS invalid_service_years,

    COUNT(*) FILTER (
        WHERE hourlyratecad < 0
    ) AS invalid_hourly_rate

FROM public.raw_employees;


-- 1. Workforce distribution by department
SELECT
    department,
    COUNT(*) AS employee_count,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM public.raw_employees),
        2
    ) AS percentage_of_workforce
FROM public.raw_employees
GROUP BY department
ORDER BY employee_count DESC;


-- 2. Workforce distribution by employment type
SELECT
    employmenttype,
    COUNT(*) AS employee_count
FROM public.raw_employees
GROUP BY employmenttype
ORDER BY employee_count DESC;


-- 3. Workforce distribution by store
SELECT
    s.storeid,
    s.storename,
    COUNT(e.employeeid) AS employee_count
FROM public.raw_stores s
LEFT JOIN public.raw_employees e
    ON e.storeid = s.storeid
GROUP BY s.storeid, s.storename
ORDER BY employee_count DESC;

-- 1. Employee distribution by gender
SELECT
    gender,
    COUNT(*) AS employee_count,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM public.raw_employees),
        2
    ) AS workforce_percentage
FROM public.raw_employees
GROUP BY gender
ORDER BY employee_count DESC;


-- 2. Employee distribution by job title
SELECT
    jobtitle,
    COUNT(*) AS employee_count
FROM public.raw_employees
GROUP BY jobtitle
ORDER BY employee_count DESC;


-- 3. Age profile
SELECT
    CASE
        WHEN ageyears < 25 THEN 'Under 25'
        WHEN ageyears BETWEEN 25 AND 34 THEN '25-34'
        WHEN ageyears BETWEEN 35 AND 44 THEN '35-44'
        WHEN ageyears BETWEEN 45 AND 54 THEN '45-54'
        ELSE '55 and above'
    END AS age_group,
    COUNT(*) AS employee_count
FROM public.raw_employees
WHERE ageyears IS NOT NULL
GROUP BY 1
ORDER BY 1;


-- 4. Length of service profile
SELECT
    CASE
        WHEN lengthofserviceyears < 1 THEN 'Under 1 year'
        WHEN lengthofserviceyears < 3 THEN '1-2 years'
        WHEN lengthofserviceyears < 5 THEN '3-4 years'
        WHEN lengthofserviceyears < 10 THEN '5-9 years'
        ELSE '10 years and above'
    END AS service_group,
    COUNT(*) AS employee_count
FROM public.raw_employees
WHERE lengthofserviceyears IS NOT NULL
GROUP BY 1
ORDER BY 1;

SELECT
    s.storeid,
    st.storename,
    COUNT(*) AS total_shifts,

    ROUND(SUM(NULLIF(TRIM(s.scheduledhours::text), '')::numeric), 2)
        AS scheduled_hours,

    ROUND(SUM(NULLIF(TRIM(s.workedhours::text), '')::numeric), 2)
        AS worked_hours,

    ROUND(SUM(NULLIF(TRIM(s.absenthours::text), '')::numeric), 2)
        AS absent_hours,

    ROUND(SUM(NULLIF(TRIM(s.overtimehours::text), '')::numeric), 2)
        AS overtime_hours,

    ROUND(SUM(NULLIF(TRIM(s.labourcostcad::text), '')::numeric), 2)
        AS total_labour_cost

FROM public.clean_staff_shifts s

LEFT JOIN public.raw_stores st
    ON s.storeid = st.storeid

GROUP BY s.storeid, st.storename

ORDER BY total_labour_cost DESC;

SELECT
    DATE_TRUNC('month', shiftdate::date)::date AS month,

    COUNT(*) AS total_shifts,

    ROUND(SUM(NULLIF(TRIM(scheduledhours::text), '')::numeric), 2)
        AS scheduled_hours,

    ROUND(SUM(NULLIF(TRIM(workedhours::text), '')::numeric), 2)
        AS worked_hours,

    ROUND(SUM(NULLIF(TRIM(absenthours::text), '')::numeric), 2)
        AS absent_hours,

    ROUND(SUM(NULLIF(TRIM(overtimehours::text), '')::numeric), 2)
        AS overtime_hours,

    ROUND(SUM(NULLIF(TRIM(labourcostcad::text), '')::numeric), 2)
        AS labour_cost

FROM public.clean_staff_shifts

GROUP BY DATE_TRUNC('month', shiftdate::date)

ORDER BY month;


SELECT
    s.employeeid,
    e.jobtitle,

    COUNT(*) AS total_shifts,

    ROUND(
        SUM(NULLIF(TRIM(s.overtimehours::text), '')::numeric), 2
    ) AS total_overtime_hours,

    ROUND(
        SUM(NULLIF(TRIM(s.workedhours::text), '')::numeric), 2
    ) AS total_worked_hours,

    ROUND(
        SUM(NULLIF(TRIM(s.labourcostcad::text), '')::numeric), 2
    ) AS total_labour_cost

FROM public.clean_staff_shifts s

LEFT JOIN public.raw_employees e
    ON s.employeeid = e.employeeid

GROUP BY s.employeeid, e.jobtitle

ORDER BY total_overtime_hours DESC

LIMIT 20;

SELECT
    e.jobtitle,
    COUNT(DISTINCT s.employeeid) AS employee_count,
    COUNT(*) AS total_shifts,
    ROUND(
        SUM(COALESCE(NULLIF(TRIM(s.overtimehours::text), '')::numeric, 0)),
        2
    ) AS total_overtime_hours,
    ROUND(
        AVG(COALESCE(NULLIF(TRIM(s.overtimehours::text), '')::numeric, 0)),
        2
    ) AS average_overtime_per_shift
FROM public.clean_staff_shifts s
JOIN public.raw_employees e
    ON s.employeeid = e.employeeid
GROUP BY e.jobtitle
ORDER BY total_overtime_hours DESC;


-- 1. Overtime by store
SELECT
    st.storeid,
    st.storename,
    COUNT(*) AS total_shifts,
    ROUND(
        SUM(COALESCE(NULLIF(TRIM(s.overtimehours::text), '')::numeric, 0)),
        2
    ) AS total_overtime_hours,
    ROUND(
        AVG(COALESCE(NULLIF(TRIM(s.overtimehours::text), '')::numeric, 0)),
        3
    ) AS average_overtime_per_shift
FROM public.clean_staff_shifts s
LEFT JOIN public.raw_stores st
    ON s.storeid = st.storeid
GROUP BY st.storeid, st.storename
ORDER BY total_overtime_hours DESC;


-- 2. Employees with the highest total overtime
SELECT
    e.employeeid,
    e.jobtitle,
    e.department,
    COUNT(*) AS total_shifts,
    ROUND(
        SUM(COALESCE(NULLIF(TRIM(s.overtimehours::text), '')::numeric, 0)),
        2
    ) AS total_overtime_hours
FROM public.clean_staff_shifts s
JOIN public.raw_employees e
    ON s.employeeid = e.employeeid
GROUP BY e.employeeid, e.jobtitle, e.department
ORDER BY total_overtime_hours DESC
LIMIT 20;

SELECT
    table_name,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name ILIKE '%sales%'
ORDER BY table_name, ordinal_position;

SELECT
    table_name,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
      'stg_sales_transactions',
      'stg_sales_line_items'
  )
ORDER BY table_name, ordinal_position;



-- 1. MONTHLY SALES PERFORMANCE (CORRECTED)

WITH transactions AS (
    SELECT DISTINCT
        transactionid,
        storeid,
        transactiondatetime,
        transactiontype
    FROM public.stg_sales_transactions
    WHERE NULLIF(TRIM(transactiondatetime), '') IS NOT NULL
      AND LOWER(TRIM(transactiondatetime)) <> 'invalid_timestamp'
),
sales AS (
    SELECT
        t.transactionid,
        DATE_TRUNC(
            'month',
            t.transactiondatetime::timestamp
        )::date AS month,
        t.transactiontype,
        l.quantity::numeric AS quantity,
        l.unitpricecad::numeric AS unit_price
    FROM transactions t
    JOIN public.stg_sales_line_items l
        ON t.transactionid = l.transactionid
)
SELECT
    month,
    COUNT(DISTINCT CASE
        WHEN transactiontype = 'Sale' THEN transactionid
    END) AS sales_transactions,
    COUNT(DISTINCT CASE
        WHEN transactiontype = 'Return' THEN transactionid
    END) AS return_transactions,
    ROUND(SUM(CASE
        WHEN transactiontype = 'Sale'
        THEN quantity * unit_price
        ELSE 0
    END), 2) AS gross_sales_cad,
    ROUND(SUM(CASE
        WHEN transactiontype = 'Return'
        THEN ABS(quantity * unit_price)
        ELSE 0
    END), 2) AS returns_value_cad,
    ROUND(SUM(quantity * unit_price), 2)
        AS net_merchandise_value_cad
FROM sales
GROUP BY month
ORDER BY month;



-- 2. VALIDATE DISCOUNTS AND COSTS
-- Separate sales and returns

SELECT
    t.transactiontype,
    COUNT(*) AS line_item_count,

    ROUND(
        SUM(
            NULLIF(TRIM(l.quantity), '')::numeric
        ), 2
    ) AS total_quantity,

    ROUND(
        SUM(
            NULLIF(TRIM(l.discountamountcad), '')::numeric
        ), 2
    ) AS total_discount_cad,

    ROUND(
        SUM(
            NULLIF(TRIM(l.unitpricecad), '')::numeric
            *
            NULLIF(TRIM(l.quantity), '')::numeric
        ), 2
    ) AS signed_sales_value_cad,

    ROUND(
        SUM(
            NULLIF(TRIM(l.unitcostatsalecad), '')::numeric
            *
            NULLIF(TRIM(l.quantity), '')::numeric
        ), 2
    ) AS signed_cost_value_cad

FROM public.stg_sales_transactions t

JOIN public.stg_sales_line_items l
    ON t.transactionid = l.transactionid

WHERE LOWER(TRIM(t.transactiontype))
    IN ('sale', 'return')

GROUP BY t.transactiontype
ORDER BY t.transactiontype;



-- 3. CHECK TRANSACTION DUPLICATES

SELECT
    transactionid,
    COUNT(*) AS occurrence_count
FROM public.stg_sales_transactions
GROUP BY transactionid
HAVING COUNT(*) > 1
ORDER BY occurrence_count DESC, transactionid;


-- 4. COMPARE LINE ITEM COUNTS

SELECT
    (SELECT COUNT(*)
     FROM public.stg_sales_line_items)
        AS original_line_item_count,

    (SELECT COUNT(*)
     FROM public.stg_sales_transactions)
        AS transaction_row_count,

    (SELECT COUNT(DISTINCT transactionid)
     FROM public.stg_sales_transactions)
        AS unique_transaction_count,

    (SELECT COUNT(*)
     FROM public.stg_sales_transactions t
     JOIN public.stg_sales_line_items l
       ON t.transactionid = l.transactionid)
        AS joined_line_item_count;



-- 5. INSPECT COMPLETE DUPLICATE TRANSACTION RECORDS

SELECT
    transactionid,
    COUNT(*) AS occurrence_count,

    COUNT(DISTINCT TO_JSONB(t)::text)
        AS distinct_record_versions,

    JSONB_AGG(TO_JSONB(t))
        AS transaction_records

FROM public.stg_sales_transactions t

WHERE transactionid IN (
    'TX00000071',
    'TX00000411',
    'TX00001501',
    'TX00003001'
)

GROUP BY transactionid
ORDER BY transactionid;



-- 6. CHECK LINE ITEMS BELONGING TO DUPLICATE TRANSACTIONS

SELECT
    transactionid,
    COUNT(*) AS line_item_count,
    COUNT(DISTINCT saleslineid) AS unique_line_items

FROM public.stg_sales_line_items

WHERE transactionid IN (
    'TX00000071',
    'TX00000411',
    'TX00001501',
    'TX00003001'
)

GROUP BY transactionid
ORDER BY transactionid;



-- 7. CREATE DEDUPLICATED SALES TRANSACTIONS

DROP TABLE IF EXISTS public.clean_sales_transactions;

CREATE TABLE public.clean_sales_transactions AS
SELECT DISTINCT ON (transactionid)
    *
FROM public.stg_sales_transactions
ORDER BY transactionid;


-- 8. VERIFY THE CLEANED TABLE

SELECT
    COUNT(*) AS cleaned_transaction_count,
    COUNT(DISTINCT transactionid)
        AS unique_transaction_count
FROM public.clean_sales_transactions;



DROP TABLE IF EXISTS public.clean_sales_transactions;

CREATE TABLE public.clean_sales_transactions AS
SELECT DISTINCT ON (transactionid)
    *
FROM public.stg_sales_transactions
ORDER BY transactionid;

SELECT COUNT(*) AS cleaned_transaction_count,
       COUNT(DISTINCT transactionid) AS unique_transaction_count
FROM public.clean_sales_transactions;

SELECT transactionid, COUNT(*) AS occurrence_count
FROM public.clean_sales_transactions
GROUP BY transactionid
HAVING COUNT(*) > 1;

SELECT
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE transactiondatetime IS NULL
           OR TRIM(transactiondatetime) = ''
           OR LOWER(TRIM(transactiondatetime)) = 'invalid_timestamp'
    ) AS invalid_timestamps
FROM public.clean_sales_transactions;

DROP TABLE IF EXISTS public.final_sales_transactions;

CREATE TABLE public.final_sales_transactions AS
SELECT *
FROM public.clean_sales_transactions
WHERE transactiondatetime IS NOT NULL
  AND TRIM(transactiondatetime) <> ''
  AND LOWER(TRIM(transactiondatetime)) <> 'invalid_timestamp';


  SELECT COUNT(*) AS final_transaction_count
FROM public.final_sales_transactions;


-- MONTHLY SALES PERFORMANCE

SELECT
    DATE_TRUNC(
        'month',
        t.transactiondatetime::timestamp
    )::date AS month,

    COUNT(DISTINCT t.transactionid)
        FILTER (WHERE LOWER(TRIM(t.transactiontype)) = 'sale')
        AS sales_transactions,

    COUNT(DISTINCT t.transactionid)
        FILTER (WHERE LOWER(TRIM(t.transactiontype)) = 'return')
        AS return_transactions,

    ROUND(
        SUM(
            CASE
                WHEN LOWER(TRIM(t.transactiontype)) = 'sale'
                THEN ABS(
                    l.quantity::numeric *
                    l.unitpricecad::numeric
                )
                ELSE 0
            END
        ), 2
    ) AS gross_sales_cad,

    ROUND(
        SUM(
            CASE
                WHEN LOWER(TRIM(t.transactiontype)) = 'return'
                THEN ABS(
                    l.quantity::numeric *
                    l.unitpricecad::numeric
                )
                ELSE 0
            END
        ), 2
    ) AS returns_value_cad,

    ROUND(
        SUM(
            CASE
                WHEN LOWER(TRIM(t.transactiontype)) = 'sale'
                THEN ABS(
                    l.quantity::numeric *
                    l.unitpricecad::numeric
                )
                WHEN LOWER(TRIM(t.transactiontype)) = 'return'
                THEN -ABS(
                    l.quantity::numeric *
                    l.unitpricecad::numeric
                )
                ELSE 0
            END
        ), 2
    ) AS net_merchandise_value_cad

FROM public.final_sales_transactions t

JOIN public.stg_sales_line_items l
    ON t.transactionid = l.transactionid

GROUP BY 1
ORDER BY 1;



-- =========================================================
-- STORE-LEVEL SALES PERFORMANCE
-- =========================================================

WITH store_transaction_metrics AS (
    SELECT
        t.storeid,

        COUNT(DISTINCT t.transactionid)
            FILTER (
                WHERE LOWER(TRIM(t.transactiontype)) = 'sale'
            ) AS sales_transactions,

        COUNT(DISTINCT t.transactionid)
            FILTER (
                WHERE LOWER(TRIM(t.transactiontype)) = 'return'
            ) AS return_transactions,

        COUNT(DISTINCT t.transactionid) AS total_transactions

    FROM public.final_sales_transactions AS t
    GROUP BY t.storeid
),

store_financial_metrics AS (
    SELECT
        t.storeid,

        ROUND(
            SUM(
                l.quantity::NUMERIC * l.unitpricecad::NUMERIC
            ) FILTER (
                WHERE LOWER(TRIM(t.transactiontype)) = 'sale'
            ), 2
        ) AS gross_sales_cad,

        ROUND(
            SUM(
                ABS(
                    l.quantity::NUMERIC * l.unitpricecad::NUMERIC
                )
            ) FILTER (
                WHERE LOWER(TRIM(t.transactiontype)) = 'return'
            ), 2
        ) AS returns_value_cad,

        ROUND(
            SUM(
                l.quantity::NUMERIC * l.unitpricecad::NUMERIC
            ), 2
        ) AS net_sales_cad,

        ROUND(
            SUM(l.discountamountcad::NUMERIC), 2
        ) AS total_discount_cad,

        ROUND(
            SUM(
                l.quantity::NUMERIC * l.unitcostatsalecad::NUMERIC
            ), 2
        ) AS net_cost_of_goods_cad

    FROM public.final_sales_transactions AS t
    JOIN public.stg_sales_line_items AS l
        ON t.transactionid = l.transactionid

    GROUP BY t.storeid
)

SELECT
    s.storeid,
    s.storename,

    COALESCE(tm.sales_transactions, 0)
        AS sales_transactions,

    COALESCE(tm.return_transactions, 0)
        AS return_transactions,

    COALESCE(tm.total_transactions, 0)
        AS total_transactions,

    COALESCE(fm.gross_sales_cad, 0)
        AS gross_sales_cad,

    COALESCE(fm.returns_value_cad, 0)
        AS returns_value_cad,

    COALESCE(fm.net_sales_cad, 0)
        AS net_sales_cad,

    COALESCE(fm.total_discount_cad, 0)
        AS total_discount_cad,

    COALESCE(fm.net_cost_of_goods_cad, 0)
        AS net_cost_of_goods_cad,

    ROUND(
        COALESCE(fm.net_sales_cad, 0)
        - COALESCE(fm.net_cost_of_goods_cad, 0),
        2
    ) AS gross_profit_cad

FROM public.raw_stores AS s

LEFT JOIN store_transaction_metrics AS tm
    ON s.storeid = tm.storeid

LEFT JOIN store_financial_metrics AS fm
    ON s.storeid = fm.storeid

ORDER BY net_sales_cad DESC;



-- =========================================================
-- WORKFORCE AND STAFFING ANALYSIS
-- =========================================================


-- 1. EMPLOYEE WORKFORCE PROFILE BY STORE

SELECT
    s.storeid,
    s.storename,
    COUNT(e.employeeid) AS total_employees,
    COUNT(DISTINCT e.department) AS departments,
    COUNT(DISTINCT e.jobtitle) AS job_roles,

    ROUND(AVG(e.ageyears)::NUMERIC, 1)
        AS average_employee_age,

    ROUND(AVG(e.lengthofserviceyears)::NUMERIC, 2)
        AS average_years_of_service,

    ROUND(AVG(e.hourlyratecad)::NUMERIC, 2)
        AS average_hourly_rate_cad

FROM public.raw_stores AS s

LEFT JOIN public.raw_employees AS e
    ON s.storeid = e.storeid

GROUP BY s.storeid, s.storename
ORDER BY total_employees DESC;



-- 2. EMPLOYEE DISTRIBUTION BY DEPARTMENT AND EMPLOYMENT TYPE

SELECT
    s.storename,
    e.department,
    e.employmenttype,
    COUNT(e.employeeid) AS employee_count,
    ROUND(AVG(e.hourlyratecad)::NUMERIC, 2)
        AS average_hourly_rate_cad,
    ROUND(AVG(e.lengthofserviceyears)::NUMERIC, 2)
        AS average_service_years

FROM public.raw_employees AS e

LEFT JOIN public.raw_stores AS s
    ON e.storeid = s.storeid

GROUP BY
    s.storename,
    e.department,
    e.employmenttype

ORDER BY
    s.storename,
    employee_count DESC;


-- 3. STAFF SHIFT AND LABOUR PERFORMANCE BY STORE

WITH shift_data AS (
    SELECT
        shiftid,
        employeeid,
        storeid,

        COALESCE(
            NULLIF(TRIM(scheduledhours), '')::NUMERIC, 0
        ) AS scheduled_hours,

        COALESCE(
            NULLIF(TRIM(workedhours), '')::NUMERIC, 0
        ) AS worked_hours,

        COALESCE(
            NULLIF(TRIM(absenthours), '')::NUMERIC, 0
        ) AS absent_hours,

        COALESCE(
            NULLIF(TRIM(overtimehours), '')::NUMERIC, 0
        ) AS overtime_hours,

        COALESCE(
            NULLIF(TRIM(labourcostcad), '')::NUMERIC, 0
        ) AS labour_cost

    FROM public.stg_staff_shifts
),

store_shift_metrics AS (
    SELECT
        storeid,
        COUNT(*) AS total_shifts,
        COUNT(DISTINCT employeeid) AS employees_with_shifts,

        ROUND(SUM(scheduled_hours), 2)
            AS total_scheduled_hours,

        ROUND(SUM(worked_hours), 2)
            AS total_worked_hours,

        ROUND(SUM(absent_hours), 2)
            AS total_absent_hours,

        ROUND(SUM(overtime_hours), 2)
            AS total_overtime_hours,

        ROUND(SUM(labour_cost), 2)
            AS total_labour_cost_cad

    FROM shift_data
    GROUP BY storeid
)

SELECT
    s.storeid,
    s.storename,

    COALESCE(m.total_shifts, 0) AS total_shifts,

    COALESCE(m.employees_with_shifts, 0)
        AS employees_with_shifts,

    COALESCE(m.total_scheduled_hours, 0)
        AS total_scheduled_hours,

    COALESCE(m.total_worked_hours, 0)
        AS total_worked_hours,

    COALESCE(m.total_absent_hours, 0)
        AS total_absent_hours,

    COALESCE(m.total_overtime_hours, 0)
        AS total_overtime_hours,

    COALESCE(m.total_labour_cost_cad, 0)
        AS total_labour_cost_cad,

    ROUND(
        100.0 * COALESCE(m.total_absent_hours, 0)
        / NULLIF(m.total_scheduled_hours, 0),
        2
    ) AS absence_rate_percent,

    ROUND(
        100.0 * COALESCE(m.total_overtime_hours, 0)
        / NULLIF(m.total_worked_hours, 0),
        2
    ) AS overtime_rate_percent,

    ROUND(
        COALESCE(m.total_labour_cost_cad, 0)
        / NULLIF(m.total_worked_hours, 0),
        2
    ) AS labour_cost_per_worked_hour_cad

FROM public.raw_stores AS s

LEFT JOIN store_shift_metrics AS m
    ON s.storeid = m.storeid

ORDER BY total_labour_cost_cad DESC;


-- 4. EMPLOYEE-LEVEL ATTENDANCE AND SHIFT PERFORMANCE

SELECT
    e.employeeid,
    e.storeid,
    s.storename,
    e.department,
    e.jobtitle,
    e.employmenttype,

    COUNT(sh.shiftid) AS total_shifts,

    ROUND(
        SUM(NULLIF(TRIM(sh.scheduledhours), '')::NUMERIC), 2
    ) AS scheduled_hours,

    ROUND(
        SUM(NULLIF(TRIM(sh.workedhours), '')::NUMERIC), 2
    ) AS worked_hours,

    ROUND(
        SUM(NULLIF(TRIM(sh.absenthours), '')::NUMERIC), 2
    ) AS absent_hours,

    ROUND(
        SUM(NULLIF(TRIM(sh.overtimehours), '')::NUMERIC), 2
    ) AS overtime_hours,

    ROUND(
        SUM(NULLIF(TRIM(sh.labourcostcad), '')::NUMERIC), 2
    ) AS labour_cost_cad

FROM public.raw_employees AS e

LEFT JOIN public.raw_stores AS s
    ON e.storeid = s.storeid

LEFT JOIN public.stg_staff_shifts AS sh
    ON e.employeeid = sh.employeeid

GROUP BY
    e.employeeid,
    e.storeid,
    s.storename,
    e.department,
    e.jobtitle,
    e.employmenttype

ORDER BY worked_hours DESC;



-- =========================================================
-- LABOUR COST AND STAFFING TRENDS
-- =========================================================

-- 1. MONTHLY LABOUR COST AND STAFFING PERFORMANCE

SELECT
    DATE_TRUNC('month', shiftdate::DATE)::DATE AS month,

    COUNT(*) AS total_shifts,

    COUNT(DISTINCT employeeid) AS employees_scheduled,

    ROUND(
        SUM(NULLIF(TRIM(scheduledhours), '')::NUMERIC), 2
    ) AS scheduled_hours,

    ROUND(
        SUM(NULLIF(TRIM(workedhours), '')::NUMERIC), 2
    ) AS worked_hours,

    ROUND(
        SUM(NULLIF(TRIM(overtimehours), '')::NUMERIC), 2
    ) AS overtime_hours,

    ROUND(
        SUM(NULLIF(TRIM(absenthours), '')::NUMERIC), 2
    ) AS absent_hours,

    ROUND(
        SUM(NULLIF(TRIM(labourcostcad), '')::NUMERIC), 2
    ) AS total_labour_cost_cad

FROM public.stg_staff_shifts

GROUP BY DATE_TRUNC('month', shiftdate::DATE)

ORDER BY month;


-- =========================================================
-- LABOUR COST BY STORE AND DEPARTMENT
-- =========================================================

SELECT
    s.storeid,
    s.storename,
    e.department,

    COUNT(*) AS total_shifts,

    COUNT(DISTINCT sh.employeeid)
        AS employees,

    ROUND(
        SUM(sh.scheduledhours::NUMERIC), 2
    ) AS scheduled_hours,

    ROUND(
        SUM(sh.workedhours::NUMERIC), 2
    ) AS worked_hours,

    ROUND(
        SUM(sh.overtimehours::NUMERIC), 2
    ) AS overtime_hours,

    ROUND(
        SUM(sh.absenthours::NUMERIC), 2
    ) AS absent_hours,

    ROUND(
        SUM(sh.labourcostcad::NUMERIC), 2
    ) AS total_labour_cost_cad,

    ROUND(
        SUM(sh.labourcostcad::NUMERIC)
        / NULLIF(SUM(sh.workedhours::NUMERIC), 0),
        2
    ) AS labour_cost_per_worked_hour_cad

FROM public.stg_staff_shifts sh

LEFT JOIN public.raw_employees e
    ON sh.employeeid = e.employeeid

LEFT JOIN public.raw_stores s
    ON sh.storeid = s.storeid

GROUP BY
    s.storeid,
    s.storename,
    e.department

ORDER BY
    total_labour_cost_cad DESC;


    -- =========================================================
-- TASK 1 VS TASK 2 EMPLOYEE ABSENCE COMPARISON
-- =========================================================

WITH employee_absence AS (
    SELECT
        employeeid,
        storeid,
        department,
        employmenttype,

        NULLIF(
            BTRIM(task1scheduledhours2025::TEXT), ''
        )::NUMERIC AS task1_scheduled_hours,

        NULLIF(
            BTRIM(task1absenthours::TEXT), ''
        )::NUMERIC AS task1_absent_hours,

        NULLIF(
            BTRIM(task2scheduledhours2025::TEXT), ''
        )::NUMERIC AS task2_scheduled_hours,

        NULLIF(
            BTRIM(task2absenthours2025::TEXT), ''
        )::NUMERIC AS task2_absent_hours

    FROM public.raw_employees
)

SELECT
    storeid,
    department,
    employmenttype,

    COUNT(*) AS employee_count,

    ROUND(
        SUM(task1_scheduled_hours), 2
    ) AS task1_scheduled_hours,

    ROUND(
        SUM(task1_absent_hours), 2
    ) AS task1_absent_hours,

    ROUND(
        100.0 * SUM(task1_absent_hours)
        / NULLIF(SUM(task1_scheduled_hours), 0),
        2
    ) AS task1_absence_rate_pct,

    ROUND(
        SUM(task2_scheduled_hours), 2
    ) AS task2_scheduled_hours,

    ROUND(
        SUM(task2_absent_hours), 2
    ) AS task2_absent_hours,

    ROUND(
        100.0 * SUM(task2_absent_hours)
        / NULLIF(SUM(task2_scheduled_hours), 0),
        2
    ) AS task2_absence_rate_pct,

    ROUND(
        (
            100.0 * SUM(task2_absent_hours)
            / NULLIF(SUM(task2_scheduled_hours), 0)
        )
        -
        (
            100.0 * SUM(task1_absent_hours)
            / NULLIF(SUM(task1_scheduled_hours), 0)
        ),
        2
    ) AS absence_rate_change_percentage_points

FROM employee_absence

GROUP BY
    storeid,
    department,
    employmenttype

ORDER BY
    absence_rate_change_percentage_points DESC NULLS LAST;


    -- =========================================================
-- WEEKLY STAFFING AND ATTENDANCE PATTERNS
-- =========================================================

SELECT
    EXTRACT(
        ISODOW FROM shiftdate::DATE
    ) AS weekday_number,

    TO_CHAR(
        shiftdate::DATE,
        'FMDay'
    ) AS weekday,

    COUNT(*) AS total_shifts,

    COUNT(DISTINCT employeeid)
        AS employees_scheduled,

    ROUND(
        SUM(scheduledhours::NUMERIC), 2
    ) AS scheduled_hours,

    ROUND(
        SUM(workedhours::NUMERIC), 2
    ) AS worked_hours,

    ROUND(
        SUM(absenthours::NUMERIC), 2
    ) AS absent_hours,

    ROUND(
        SUM(overtimehours::NUMERIC), 2
    ) AS overtime_hours,

    ROUND(
        SUM(labourcostcad::NUMERIC), 2
    ) AS labour_cost_cad,

    ROUND(
        100.0 * SUM(absenthours::NUMERIC)
        / NULLIF(SUM(scheduledhours::NUMERIC), 0),
        2
    ) AS absence_rate_pct

FROM public.stg_staff_shifts

GROUP BY
    EXTRACT(ISODOW FROM shiftdate::DATE),
    TO_CHAR(shiftdate::DATE, 'FMDay')

ORDER BY
    weekday_number;


    -- =========================================================
-- SALES PERFORMANCE BY DAY OF THE WEEK
-- =========================================================

SELECT
    EXTRACT(
        ISODOW FROM transaction_datetime
    ) AS weekday_number,

    TO_CHAR(
        transaction_datetime,
        'FMDay'
    ) AS weekday,

    COUNT(DISTINCT transactionid)
        FILTER (
            WHERE transactiontype = 'Sale'
        ) AS sales_transactions,

    COUNT(DISTINCT transactionid)
        FILTER (
            WHERE transactiontype = 'Return'
        ) AS return_transactions,

    ROUND(
        SUM(gross_sales_cad)
        FILTER (
            WHERE transactiontype = 'Sale'
        ),
        2
    ) AS gross_sales_cad,

    ROUND(
        SUM(net_sales_cad)
        FILTER (
            WHERE transactiontype = 'Sale'
        ),
        2
    ) AS net_sales_cad,

    ROUND(
        SUM(gross_sales_cad)
        FILTER (
            WHERE transactiontype = 'Return'
        ),
        2
    ) AS return_value_cad,

    ROUND(
        SUM(gross_profit_cad),
        2
    ) AS gross_profit_cad

FROM public.vw_sales_fact

GROUP BY
    EXTRACT(ISODOW FROM transaction_datetime),
    TO_CHAR(transaction_datetime, 'FMDay')

ORDER BY
    weekday_number;


    -- =========================================================
-- SALES PERFORMANCE BY PRODUCT CATEGORY
-- =========================================================

SELECT
    COALESCE(category, 'Unknown Category')
        AS product_category,

    COUNT(DISTINCT productid)
        AS number_of_products,

    COUNT(DISTINCT transactionid)
        FILTER (
            WHERE transactiontype = 'Sale'
        ) AS sales_transactions,

    COUNT(DISTINCT transactionid)
        FILTER (
            WHERE transactiontype = 'Return'
        ) AS return_transactions,

    ROUND(
        SUM(gross_sales_cad)
        FILTER (
            WHERE transactiontype = 'Sale'
        ),
        2
    ) AS gross_sales_cad,

    ROUND(
        SUM(discount_cad)
        FILTER (
            WHERE transactiontype = 'Sale'
        ),
        2
    ) AS sales_discount_cad,

    ROUND(
        SUM(net_sales_cad)
        FILTER (
            WHERE transactiontype = 'Sale'
        ),
        2
    ) AS net_sales_cad,

    ROUND(
        ABS(
            SUM(net_sales_cad)
            FILTER (
                WHERE transactiontype = 'Return'
            )
        ),
        2
    ) AS returns_value_cad,

    ROUND(
        SUM(gross_profit_cad),
        2
    ) AS net_gross_profit_cad

FROM public.vw_sales_fact

GROUP BY
    COALESCE(category, 'Unknown Category')

ORDER BY
    net_sales_cad DESC NULLS LAST;


    -- =========================================================
-- TOP 20 PRODUCTS BY SALES PERFORMANCE
-- =========================================================

SELECT
    productid,
    productname,
    COALESCE(category, 'Unknown Category')
        AS product_category,

    SUM(quantity) FILTER (
        WHERE transactiontype = 'Sale'
    ) AS units_sold,

    COUNT(DISTINCT transactionid) FILTER (
        WHERE transactiontype = 'Sale'
    ) AS sales_transactions,

    ROUND(
        SUM(gross_sales_cad) FILTER (
            WHERE transactiontype = 'Sale'
        ),
        2
    ) AS gross_sales_cad,

    ROUND(
        SUM(discount_cad) FILTER (
            WHERE transactiontype = 'Sale'
        ),
        2
    ) AS discounts_cad,

    ROUND(
        SUM(net_sales_cad) FILTER (
            WHERE transactiontype = 'Sale'
        ),
        2
    ) AS net_sales_cad,

    ROUND(
        ABS(
            SUM(net_sales_cad) FILTER (
                WHERE transactiontype = 'Return'
            )
        ),
        2
    ) AS returns_value_cad,

    ROUND(
        SUM(gross_profit_cad),
        2
    ) AS net_gross_profit_cad

FROM public.vw_sales_fact

GROUP BY
    productid,
    productname,
    COALESCE(category, 'Unknown Category')

ORDER BY
    net_sales_cad DESC NULLS LAST

LIMIT 20;


-- =========================================================
-- BOTTOM 20 PRODUCTS BY SALES PERFORMANCE
-- =========================================================

SELECT
    productid,
    productname,

    COALESCE(category, 'Unknown Category')
        AS product_category,

    SUM(quantity) FILTER (
        WHERE transactiontype = 'Sale'
    ) AS units_sold,

    COUNT(DISTINCT transactionid) FILTER (
        WHERE transactiontype = 'Sale'
    ) AS sales_transactions,

    ROUND(
        SUM(gross_sales_cad) FILTER (
            WHERE transactiontype = 'Sale'
        ),
        2
    ) AS gross_sales_cad,

    ROUND(
        SUM(discount_cad) FILTER (
            WHERE transactiontype = 'Sale'
        ),
        2
    ) AS discounts_cad,

    ROUND(
        SUM(net_sales_cad) FILTER (
            WHERE transactiontype = 'Sale'
        ),
        2
    ) AS net_sales_cad,

    ROUND(
        ABS(
            SUM(net_sales_cad) FILTER (
                WHERE transactiontype = 'Return'
            )
        ),
        2
    ) AS returns_value_cad,

    ROUND(
        SUM(gross_profit_cad),
        2
    ) AS net_gross_profit_cad

FROM public.vw_sales_fact

GROUP BY
    productid,
    productname,
    COALESCE(category, 'Unknown Category')

ORDER BY
    net_sales_cad ASC NULLS LAST

LIMIT 20;


-- =========================================================
-- RETURNS ANALYSIS BY PRODUCT CATEGORY
-- =========================================================

SELECT
    COALESCE(category, 'Unknown Category')
        AS product_category,

    COUNT(DISTINCT productid)
        AS number_of_products,

    COUNT(DISTINCT transactionid)
        FILTER (
            WHERE transactiontype = 'Sale'
        ) AS sales_transactions,

    COUNT(DISTINCT transactionid)
        FILTER (
            WHERE transactiontype = 'Return'
        ) AS return_transactions,

    ROUND(
        SUM(gross_sales_cad)
        FILTER (
            WHERE transactiontype = 'Sale'
        ),
        2
    ) AS gross_sales_cad,

    ROUND(
        ABS(
            SUM(net_sales_cad)
            FILTER (
                WHERE transactiontype = 'Return'
            )
        ),
        2
    ) AS return_value_cad,

    ROUND(
        100.0 *
        ABS(
            SUM(net_sales_cad)
            FILTER (
                WHERE transactiontype = 'Return'
            )
        )
        /
        NULLIF(
            SUM(gross_sales_cad)
            FILTER (
                WHERE transactiontype = 'Sale'
            ),
            0
        ),
        2
    ) AS return_value_as_pct_of_gross_sales,

    ROUND(
        SUM(gross_profit_cad),
        2
    ) AS net_gross_profit_cad

FROM public.vw_sales_fact

GROUP BY
    COALESCE(category, 'Unknown Category')

ORDER BY
    return_value_cad DESC;


    -- =========================================================
-- STORE AND PRODUCT CATEGORY PERFORMANCE
-- =========================================================

SELECT
    sf.storeid,
    COALESCE(s.storename, 'Unknown Store') AS store_name,

    COALESCE(
        sf.category,
        'Unknown Category'
    ) AS product_category,

    COUNT(DISTINCT sf.productid)
        AS number_of_products,

    COUNT(DISTINCT sf.transactionid)
        FILTER (
            WHERE sf.transactiontype = 'Sale'
        ) AS sales_transactions,

    SUM(sf.quantity)
        FILTER (
            WHERE sf.transactiontype = 'Sale'
        ) AS units_sold,

    ROUND(
        SUM(sf.gross_sales_cad)
        FILTER (
            WHERE sf.transactiontype = 'Sale'
        ),
        2
    ) AS gross_sales_cad,

    ROUND(
        SUM(sf.discount_cad)
        FILTER (
            WHERE sf.transactiontype = 'Sale'
        ),
        2
    ) AS discounts_cad,

    ROUND(
        SUM(sf.net_sales_cad),
        2
    ) AS net_sales_after_returns_cad,

    ROUND(
        SUM(sf.gross_profit_cad),
        2
    ) AS net_gross_profit_cad

FROM public.vw_sales_fact sf

LEFT JOIN public.raw_stores s
    ON sf.storeid = s.storeid

GROUP BY
    sf.storeid,
    s.storename,
    COALESCE(sf.category, 'Unknown Category')

ORDER BY
    sf.storeid,
    net_sales_after_returns_cad DESC;


    -- =========================================================
-- AVERAGE TRANSACTION VALUE AND BASKET SIZE BY STORE
-- =========================================================

WITH transaction_totals AS (
    SELECT
        storeid,
        transactionid,

        SUM(quantity) AS units_per_transaction,

        SUM(gross_sales_cad) AS gross_transaction_value,

        SUM(net_sales_cad) AS net_transaction_value,

        SUM(gross_profit_cad) AS transaction_gross_profit

    FROM public.vw_sales_fact

    WHERE LOWER(TRIM(transactiontype)) = 'sale'

    GROUP BY
        storeid,
        transactionid
)

SELECT
    t.storeid,

    COALESCE(s.storename, 'Unknown Store')
        AS store_name,

    COUNT(*) AS total_sales_transactions,

    ROUND(
        SUM(t.gross_transaction_value),
        2
    ) AS total_gross_sales_cad,

    ROUND(
        SUM(t.net_transaction_value),
        2
    ) AS total_net_sales_cad,

    ROUND(
        AVG(t.net_transaction_value),
        2
    ) AS average_transaction_value_cad,

    ROUND(
        AVG(t.units_per_transaction),
        2
    ) AS average_units_per_transaction,

    ROUND(
        SUM(t.transaction_gross_profit),
        2
    ) AS total_gross_profit_cad

FROM transaction_totals t

LEFT JOIN public.raw_stores s
    ON t.storeid = s.storeid

GROUP BY
    t.storeid,
    s.storename

ORDER BY
    average_transaction_value_cad DESC;


    -- =========================================================
-- FINAL SALES DATA VALIDATION
-- =========================================================

-- 1. Overall sales fact record validation

SELECT
    COUNT(*) AS total_sales_lines,

    COUNT(DISTINCT saleslineid)
        AS unique_sales_line_ids,

    COUNT(*) - COUNT(DISTINCT saleslineid)
        AS duplicate_sales_lines,

    COUNT(*) FILTER (
        WHERE product_match_status = 'Unknown product'
    ) AS unmatched_product_lines,

    COUNT(*) FILTER (
        WHERE transactionid IS NULL
    ) AS missing_transaction_ids,

    COUNT(*) FILTER (
        WHERE productid IS NULL
    ) AS missing_product_ids

FROM public.vw_sales_fact;


-- 2. Sales and returns reconciliation

SELECT
    transactiontype,

    COUNT(DISTINCT transactionid)
        AS total_transactions,

    COUNT(*) AS total_sales_lines,

    ROUND(
        SUM(gross_sales_cad),
        2
    ) AS gross_sales_cad,

    ROUND(
        SUM(discount_cad),
        2
    ) AS discount_cad,

    ROUND(
        SUM(net_sales_cad),
        2
    ) AS net_sales_cad,

    ROUND(
        SUM(total_cost_cad),
        2
    ) AS total_cost_cad,

    ROUND(
        SUM(gross_profit_cad),
        2
    ) AS gross_profit_cad

FROM public.vw_sales_fact

GROUP BY transactiontype

ORDER BY transactiontype;


-- 3. Check for duplicate transaction records
-- in the final transaction table

SELECT
    transactionid,
    COUNT(*) AS occurrences

FROM public.final_sales_transactions

GROUP BY transactionid

HAVING COUNT(*) > 1

ORDER BY occurrences DESC;

-- MEGA SUPERMART: CHECK STOREFootfall TABLE

SELECT
    table_name,
    column_name,
    data_type,
    ordinal_position
FROM information_schema.columns
WHERE table_schema = 'public'
  AND (
      table_name ILIKE '%footfall%'
      OR column_name ILIKE '%footfall%'
  )
ORDER BY table_name, ordinal_position;

-- =========================================================
-- STORE FOOTFALL: CREATE STAGING TABLE
-- =========================================================

DROP TABLE IF EXISTS stg_store_footfall;

CREATE TABLE stg_store_footfall (
    storeid          TEXT,
    observationdate  DATE,
    hourofday        INTEGER,
    visitorcount     INTEGER
);

-- Confirm that the table was created
SELECT
    column_name,
    data_type,
    ordinal_position
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'stg_store_footfall'
ORDER BY ordinal_position;

-- =====================================================
-- STORE FOOTFALL: CREATE STAGING TABLE
-- =====================================================

DROP TABLE IF EXISTS stg_store_footfall;

CREATE TABLE stg_store_footfall (
    storeid TEXT,
    observationdate DATE,
    hourofday INTEGER,
    visitorcount INTEGER
);

-- Confirm table creation
SELECT *
FROM stg_store_footfall
LIMIT 5;

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT storeid) AS unique_stores,
    MIN(observationdate) AS first_date,
    MAX(observationdate) AS last_date,
    MIN(hourofday) AS earliest_hour,
    MAX(hourofday) AS latest_hour,
    SUM(visitorcount) AS total_visitors
FROM stg_store_footfall;

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT storeid) AS unique_stores,
    MIN(observationdate) AS first_date,
    MAX(observationdate) AS last_date,
    MIN(hourofday) AS earliest_hour,
    MAX(hourofday) AS latest_hour,
    SUM(visitorcount) AS total_visitors
FROM stg_store_footfall;

-- =====================================================
-- STORE FOOTFALL DATA QUALITY CHECKS
-- =====================================================

-- 1. Check for missing values
SELECT
    COUNT(*) FILTER (WHERE storeid IS NULL OR TRIM(storeid) = '') AS missing_storeid,
    COUNT(*) FILTER (WHERE observationdate IS NULL) AS missing_date,
    COUNT(*) FILTER (WHERE hourofday IS NULL) AS missing_hour,
    COUNT(*) FILTER (WHERE visitorcount IS NULL) AS missing_visitorcount
FROM stg_store_footfall;

-- 2. Check for invalid hours
SELECT *
FROM stg_store_footfall
WHERE hourofday < 0 OR hourofday > 23;

-- 3. Check for negative visitor counts
SELECT *
FROM stg_store_footfall
WHERE visitorcount < 0;

-- =====================================================
-- STORE FOOTFALL DATA QUALITY CHECKS
-- =====================================================

-- 1. Check for missing values
SELECT
    COUNT(*) FILTER (WHERE storeid IS NULL OR TRIM(storeid) = '') AS missing_storeid,
    COUNT(*) FILTER (WHERE observationdate IS NULL) AS missing_date,
    COUNT(*) FILTER (WHERE hourofday IS NULL) AS missing_hour,
    COUNT(*) FILTER (WHERE visitorcount IS NULL) AS missing_visitorcount
FROM stg_store_footfall;

-- 2. Check for invalid hours
SELECT *
FROM stg_store_footfall
WHERE hourofday < 0 OR hourofday > 23;

-- 3. Check for negative visitor counts
SELECT *
FROM stg_store_footfall
WHERE visitorcount < 0;

-- 4. Check duplicate observations
SELECT
    storeid,
    observationdate,
    hourofday,
    COUNT(*) AS duplicate_count
FROM stg_store_footfall
GROUP BY storeid, observationdate, hourofday
HAVING COUNT(*) > 1
ORDER BY duplicate_count DESC;

-- 5. Check whether stores exist in the store table
SELECT DISTINCT f.storeid
FROM stg_store_footfall f
LEFT JOIN raw_stores s
    ON f.storeid = s.storeid
WHERE s.storeid IS NULL;


-- =====================================================
-- FOOTFALL DUPLICATE INVESTIGATION
-- =====================================================

-- 1. Count duplicate groups and affected records
SELECT
    COUNT(*) AS duplicate_groups,
    SUM(duplicate_count) AS records_in_duplicate_groups,
    SUM(duplicate_count - 1) AS excess_duplicate_records
FROM (
    SELECT
        storeid,
        observationdate,
        hourofday,
        COUNT(*) AS duplicate_count
    FROM stg_store_footfall
    GROUP BY storeid, observationdate, hourofday
    HAVING COUNT(*) > 1
) d;


-- 2. Inspect duplicate observations and visitor counts
SELECT
    storeid,
    observationdate,
    hourofday,
    COUNT(*) AS occurrences,
    MIN(visitorcount) AS minimum_visitors,
    MAX(visitorcount) AS maximum_visitors,
    SUM(visitorcount) AS summed_visitors
FROM stg_store_footfall
GROUP BY storeid, observationdate, hourofday
HAVING COUNT(*) > 1
ORDER BY occurrences DESC, storeid
LIMIT 30;


-- 3. Check whether the duplicate rows have identical values
SELECT
    COUNT(*) AS identical_duplicate_groups
FROM (
    SELECT
        storeid,
        observationdate,
        hourofday
    FROM stg_store_footfall
    GROUP BY
        storeid,
        observationdate,
        hourofday,
        visitorcount
    HAVING COUNT(*) > 1
) d;


-- =====================================================
-- STORE FOOTFALL: CREATE CLEANED TABLE
-- =====================================================

DROP TABLE IF EXISTS clean_store_footfall;

CREATE TABLE clean_store_footfall AS
SELECT DISTINCT
    storeid,
    observationdate,
    hourofday,
    visitorcount
FROM stg_store_footfall;


-- =============================================
-- CREATE CLEANED STORE FOOTFALL TABLE
-- =============================================

DROP TABLE IF EXISTS clean_store_footfall;

CREATE TABLE clean_store_footfall AS
SELECT DISTINCT
    storeid,
    observationdate,
    hourofday,
    visitorcount
FROM stg_store_footfall;


CREATE TABLE public.clean_store_footfall AS
SELECT DISTINCT
    storeid,
    observationdate,
    hourofday,
    visitorcount
FROM public.stg_store_footfall;

SELECT COUNT(*) AS cleaned_records
FROM public.clean_store_footfall;

-- =====================================================
-- HOURLY CUSTOMER FOOTFALL ANALYSIS
-- =====================================================

SELECT
    hourofday,
    COUNT(*) AS total_store_observations,
    SUM(visitorcount) AS total_visitors,
    ROUND(AVG(visitorcount), 2) AS average_visitors,
    MAX(visitorcount) AS highest_visitors
FROM clean_store_footfall
GROUP BY hourofday
ORDER BY hourofday;

-- =====================================================
-- STORE-LEVEL CUSTOMER FOOTFALL ANALYSIS
-- =====================================================

SELECT
    storeid,
    COUNT(*) AS total_observations,
    SUM(visitorcount) AS total_visitors,
    ROUND(AVG(visitorcount), 2) AS average_visitors_per_hour,
    MAX(visitorcount) AS highest_hourly_visitors,
    MIN(visitorcount) AS lowest_hourly_visitors
FROM clean_store_footfall
GROUP BY storeid
ORDER BY total_visitors DESC;

-- =====================================================
-- DAILY CUSTOMER FOOTFALL ANALYSIS
-- =====================================================

SELECT
    TRIM(TO_CHAR(observationdate, 'Day')) AS day_of_week,
    EXTRACT(ISODOW FROM observationdate) AS day_number,
    COUNT(*) AS total_observations,
    SUM(visitorcount) AS total_visitors,
    ROUND(AVG(visitorcount), 2) AS average_visitors,
    MAX(visitorcount) AS highest_hourly_visitors
FROM clean_store_footfall
GROUP BY
    EXTRACT(ISODOW FROM observationdate),
    TRIM(TO_CHAR(observationdate, 'Day'))
ORDER BY day_number;

-- =====================================================
-- STORE SALES VS CUSTOMER FOOTFALL ANALYSIS
-- =====================================================

WITH footfall AS (
    SELECT
        storeid,
        SUM(visitorcount) AS total_visitors,
        ROUND(AVG(visitorcount), 2) AS avg_hourly_visitors
    FROM clean_store_footfall
    GROUP BY storeid
),

sales AS (
    SELECT
        storeid,
        SUM(net_sales_cad) AS total_net_sales,
        SUM(gross_profit_cad) AS total_gross_profit,
        COUNT(DISTINCT transactionid) AS total_transactions
    FROM vw_sales_fact
    WHERE transactiontype = 'Sale'
    GROUP BY storeid
)

SELECT
    s.storeid,
    f.total_visitors,
    f.avg_hourly_visitors,
    s.total_net_sales,
    s.total_gross_profit,
    s.total_transactions,

    ROUND(
        s.total_net_sales / NULLIF(f.total_visitors, 0),
        2
    ) AS sales_per_visitor_cad,

    ROUND(
        s.total_net_sales / NULLIF(s.total_transactions, 0),
        2
    ) AS average_transaction_value_cad

FROM sales s
JOIN footfall f
    ON s.storeid = f.storeid
ORDER BY s.total_net_sales DESC;

-- =====================================================
-- CORRELATION: STORE FOOTFALL VS NET SALES
-- =====================================================

WITH footfall AS (
    SELECT
        storeid,
        SUM(visitorcount)::NUMERIC AS total_visitors
    FROM clean_store_footfall
    GROUP BY storeid
),
sales AS (
    SELECT
        storeid,
        SUM(net_sales_cad)::NUMERIC AS total_net_sales
    FROM vw_sales_fact
    WHERE transactiontype = 'Sale'
    GROUP BY storeid
)
SELECT
    COUNT(*) AS stores_analyzed,
    ROUND(
        CORR(f.total_visitors, s.total_net_sales)::NUMERIC,
        4
    ) AS footfall_sales_correlation
FROM footfall f
JOIN sales s
    ON f.storeid = s.storeid;

    -- =====================================================
-- SALES EFFICIENCY PER RECORDED VISITOR
-- =====================================================

WITH footfall AS (
    SELECT
        storeid,
        SUM(visitorcount)::NUMERIC AS total_visitors
    FROM clean_store_footfall
    GROUP BY storeid
),
sales AS (
    SELECT
        storeid,
        SUM(net_sales_cad)::NUMERIC AS total_net_sales,
        SUM(gross_profit_cad)::NUMERIC AS total_gross_profit
    FROM vw_sales_fact
    WHERE transactiontype = 'Sale'
    GROUP BY storeid
)
SELECT
    s.storeid,
    f.total_visitors,
    ROUND(s.total_net_sales, 2) AS total_net_sales_cad,
    ROUND(s.total_gross_profit, 2) AS total_gross_profit_cad,
    ROUND(
        s.total_net_sales / NULLIF(f.total_visitors, 0), 2
    ) AS sales_per_visitor_cad,
    ROUND(
        s.total_gross_profit / NULLIF(f.total_visitors, 0), 2
    ) AS gross_profit_per_visitor_cad
FROM sales s
JOIN footfall f
    ON s.storeid = f.storeid
ORDER BY sales_per_visitor_cad DESC;


-- =====================================================
-- TOP AND BOTTOM STORES BY SALES PER VISITOR
-- =====================================================

WITH footfall AS (
    SELECT
        storeid,
        SUM(visitorcount)::NUMERIC AS total_visitors
    FROM clean_store_footfall
    GROUP BY storeid
),
sales AS (
    SELECT
        storeid,
        SUM(net_sales_cad)::NUMERIC AS total_net_sales
    FROM vw_sales_fact
    WHERE transactiontype = 'Sale'
    GROUP BY storeid
),
efficiency AS (
    SELECT
        s.storeid,
        f.total_visitors,
        s.total_net_sales,
        s.total_net_sales /
            NULLIF(f.total_visitors, 0) AS sales_per_visitor
    FROM sales s
    JOIN footfall f ON s.storeid = f.storeid
)
SELECT
    storeid,
    total_visitors,
    ROUND(total_net_sales, 2) AS net_sales_cad,
    ROUND(sales_per_visitor, 2) AS sales_per_visitor_cad,
    RANK() OVER (
        ORDER BY sales_per_visitor DESC
    ) AS efficiency_rank
FROM efficiency
ORDER BY efficiency_rank;

-- =====================================================
-- MONTHLY CUSTOMER FOOTFALL ANALYSIS
-- =====================================================

SELECT
    TO_CHAR(observationdate, 'YYYY-MM') AS sales_month,
    COUNT(*) AS total_observations,
    SUM(visitorcount) AS total_visitors,
    ROUND(AVG(visitorcount), 2) AS average_visitors,
    COUNT(DISTINCT storeid) AS stores_observed
FROM clean_store_footfall
GROUP BY TO_CHAR(observationdate, 'YYYY-MM')
ORDER BY sales_month;

-- =====================================================
-- MONTHLY SALES VS CUSTOMER FOOTFALL
-- =====================================================

WITH monthly_footfall AS (
    SELECT
        DATE_TRUNC('month', observationdate)::DATE AS sales_month,
        SUM(visitorcount)::NUMERIC AS total_visitors
    FROM clean_store_footfall
    GROUP BY 1
),

monthly_sales AS (
    SELECT
        DATE_TRUNC('month', transaction_datetime)::DATE AS sales_month,
        SUM(net_sales_cad)::NUMERIC AS net_sales_cad,
        SUM(gross_profit_cad)::NUMERIC AS gross_profit_cad,
        COUNT(DISTINCT transactionid) AS total_transactions
    FROM vw_sales_fact
    WHERE transactiontype = 'Sale'
    GROUP BY 1
)

SELECT
    TO_CHAR(f.sales_month, 'YYYY-MM') AS month,
    f.total_visitors,
    ROUND(s.net_sales_cad, 2) AS net_sales_cad,
    ROUND(s.gross_profit_cad, 2) AS gross_profit_cad,
    s.total_transactions,
    ROUND(
        s.net_sales_cad / NULLIF(f.total_visitors, 0),
        2
    ) AS sales_per_visitor_cad
FROM monthly_footfall f
JOIN monthly_sales s
    ON f.sales_month = s.sales_month
ORDER BY f.sales_month;


-- =====================================================
-- MONTHLY FOOTFALL VS SALES CORRELATION
-- =====================================================

WITH monthly_footfall AS (
    SELECT
        DATE_TRUNC('month', observationdate)::DATE AS month,
        SUM(visitorcount)::NUMERIC AS total_visitors
    FROM clean_store_footfall
    GROUP BY 1
),

monthly_sales AS (
    SELECT
        DATE_TRUNC('month', transaction_datetime)::DATE AS month,
        SUM(net_sales_cad)::NUMERIC AS net_sales
    FROM vw_sales_fact
    WHERE transactiontype = 'Sale'
    GROUP BY 1
)

SELECT
    COUNT(*) AS months_analyzed,
    ROUND(
        CORR(f.total_visitors, s.net_sales)::NUMERIC,
        4
    ) AS monthly_footfall_sales_correlation
FROM monthly_footfall f
JOIN monthly_sales s
    ON f.month = s.month;


    -- STORE FOOTFALL DATA VALIDATION

-- 1. Check the number of imported records
SELECT
    COUNT(*) AS total_footfall_records,
    COUNT(DISTINCT storeid) AS total_stores,
    MIN(observationdate) AS first_observation,
    MAX(observationdate) AS last_observation,
    SUM(visitorcount) AS total_visitors
FROM stg_store_footfall;


-- 2. Check for missing values
SELECT
    COUNT(*) FILTER (WHERE storeid IS NULL) AS missing_storeid,
    COUNT(*) FILTER (WHERE observationdate IS NULL) AS missing_date,
    COUNT(*) FILTER (WHERE hourofday IS NULL) AS missing_hour,
    COUNT(*) FILTER (WHERE visitorcount IS NULL) AS missing_visitor_count
FROM stg_store_footfall;


-- 3. Check for invalid values
SELECT
    COUNT(*) FILTER (
        WHERE hourofday NOT BETWEEN 0 AND 23
    ) AS invalid_hours,
    COUNT(*) FILTER (
        WHERE visitorcount < 0
    ) AS negative_visitor_counts
FROM stg_store_footfall;


-- 4. Preview the imported records
SELECT *
FROM stg_store_footfall
ORDER BY observationdate, storeid, hourofday
LIMIT 10;

SELECT *
FROM stg_store_footfall
WHERE visitorcount IS NULL
ORDER BY observationdate, storeid, hourofday;

SELECT
    storeid,
    COUNT(*) AS missing_count_records,
    MIN(observationdate) AS first_missing_date,
    MAX(observationdate) AS last_missing_date,
    STRING_AGG(
        hourofday::text,
        ', ' ORDER BY observationdate, hourofday
    ) AS missing_hours
FROM stg_store_footfall
WHERE visitorcount IS NULL
GROUP BY storeid
ORDER BY storeid;



-- ============================================================
-- FINAL STORE FOOTFALL ANALYSIS
-- ============================================================


-- 1. MONTHLY FOOTFALL BY STORE
-- Use this result for a monthly visitor trend visual.

SELECT
    storeid,
    DATE_TRUNC('month', observationdate)::date AS month,
    COUNT(*) AS recorded_hour_slots,
    COUNT(visitorcount) AS valid_visitor_records,
    COUNT(*) FILTER (
        WHERE visitorcount IS NULL
    ) AS missing_visitor_records,
    SUM(visitorcount) AS total_visitors,
    ROUND(AVG(visitorcount), 2) AS average_visitors_per_hour
FROM stg_store_footfall
GROUP BY
    storeid,
    DATE_TRUNC('month', observationdate)
ORDER BY
    month,
    storeid;


-- 2. FOOTFALL BY HOUR OF DAY
-- Identify the busiest and quietest recorded hours.

SELECT
    hourofday,
    COUNT(*) AS recorded_store_hour_slots,
    COUNT(visitorcount) AS valid_records,
    SUM(visitorcount) AS total_visitors,
    ROUND(AVG(visitorcount), 2) AS average_visitors_per_store_hour
FROM stg_store_footfall
GROUP BY hourofday
ORDER BY hourofday;


-- 3. FOOTFALL BY DAY OF THE WEEK
-- Compare visitor patterns across weekdays.

SELECT
    EXTRACT(DOW FROM observationdate)::int AS weekday_number,
    TRIM(TO_CHAR(observationdate, 'Day')) AS weekday,
    COUNT(*) AS recorded_store_hour_slots,
    COUNT(visitorcount) AS valid_records,
    SUM(visitorcount) AS total_visitors,
    ROUND(AVG(visitorcount), 2) AS average_visitors_per_store_hour
FROM stg_store_footfall
GROUP BY
    EXTRACT(DOW FROM observationdate),
    TRIM(TO_CHAR(observationdate, 'Day'))
ORDER BY weekday_number;


-- 4. DAILY FOOTFALL AND DAILY SALES
-- Compare daily visitors with daily net sales.

WITH daily_footfall AS (
    SELECT
        observationdate AS sales_date,
        SUM(visitorcount) AS total_visitors
    FROM stg_store_footfall
    GROUP BY observationdate
),
daily_sales AS (
    SELECT
        transaction_datetime::date AS sales_date,
        SUM(net_sales_cad) AS daily_net_sales_cad
    FROM vw_sales_fact
    GROUP BY transaction_datetime::date
)
SELECT
    f.sales_date,
    f.total_visitors,
    s.daily_net_sales_cad
FROM daily_footfall f
JOIN daily_sales s
    ON f.sales_date = s.sales_date
ORDER BY f.sales_date;


-- 5. DAILY FOOTFALL AND SALES CORRELATION
-- Measure the strength of the daily relationship.

WITH daily_footfall AS (
    SELECT
        observationdate AS sales_date,
        SUM(visitorcount) AS total_visitors
    FROM stg_store_footfall
    GROUP BY observationdate
),
daily_sales AS (
    SELECT
        transaction_datetime::date AS sales_date,
        SUM(net_sales_cad) AS daily_net_sales_cad
    FROM vw_sales_fact
    GROUP BY transaction_datetime::date
),
combined_daily AS (
    SELECT
        f.sales_date,
        f.total_visitors,
        s.daily_net_sales_cad
    FROM daily_footfall f
    JOIN daily_sales s
        ON f.sales_date = s.sales_date
    WHERE f.total_visitors IS NOT NULL
)
SELECT
    COUNT(*) AS days_analyzed,
    ROUND(
        CORR(total_visitors, daily_net_sales_cad)::numeric,
        4
    ) AS daily_footfall_sales_correlation
FROM combined_daily;
