-- ================================================================
-- MEGA SUPERMART TASK 2 - STORE FOOTFALL ANALYSIS
-- Prepared by: Chijioke Justice
-- Database: megasupermartdb
--
-- Source objects evidenced in the project:
--   public.stg_store_footfall
--   public.vw_sales_fact
--
-- Footfall columns:
--   storeid, observationdate, hourofday, visitorcount
--
-- NULL visitor counts are intentionally preserved. SUM(visitorcount)
-- ignores NULL values; COUNT(visitorcount) counts only valid observations.
-- ================================================================

-- 1. FOOTFALL DATA QUALITY SUMMARY
SELECT
    COUNT(*) AS recorded_hour_slots,
    COUNT(DISTINCT storeid) AS stores_observed,
    MIN(observationdate) AS first_observation_date,
    MAX(observationdate) AS last_observation_date,
    COUNT(*) FILTER (WHERE storeid IS NULL) AS missing_storeid,
    COUNT(*) FILTER (WHERE observationdate IS NULL) AS missing_observationdate,
    COUNT(*) FILTER (WHERE hourofday IS NULL) AS missing_hourofday,
    COUNT(*) FILTER (WHERE visitorcount IS NULL) AS missing_visitorcount,
    COUNT(*) FILTER (WHERE hourofday NOT BETWEEN 0 AND 23) AS invalid_hour_values,
    COUNT(*) FILTER (WHERE visitorcount < 0) AS negative_visitor_counts
FROM public.stg_store_footfall;

-- 2. MONTHLY FOOTFALL BY STORE
SELECT
    storeid,
    DATE_TRUNC('month', observationdate)::date AS footfall_month,
    COUNT(*) AS recorded_hour_slots,
    COUNT(visitorcount) AS valid_visitor_hour_records,
    SUM(visitorcount) AS total_visitors
FROM public.stg_store_footfall
GROUP BY storeid, DATE_TRUNC('month', observationdate)::date
ORDER BY footfall_month, storeid;

-- 3. VISITOR TRAFFIC BY HOUR OF DAY
SELECT
    hourofday,
    COUNT(*) AS recorded_hour_slots,
    COUNT(visitorcount) AS valid_visitor_hour_records,
    SUM(visitorcount) AS total_visitors,
    ROUND(AVG(visitorcount), 2) AS average_visitors_per_valid_hour_record
FROM public.stg_store_footfall
GROUP BY hourofday
ORDER BY hourofday;

-- 4. VISITOR TRAFFIC BY DAY OF WEEK
SELECT
    EXTRACT(ISODOW FROM observationdate)::int AS weekday_number,
    TO_CHAR(observationdate, 'FMDay') AS weekday_name,
    COUNT(*) AS recorded_hour_slots,
    COUNT(visitorcount) AS valid_visitor_hour_records,
    SUM(visitorcount) AS total_visitors
FROM public.stg_store_footfall
GROUP BY
    EXTRACT(ISODOW FROM observationdate)::int,
    TO_CHAR(observationdate, 'FMDay')
ORDER BY weekday_number;

-- 5. DAILY FOOTFALL AND DAILY NET SALES
-- Aggregate each source independently before joining so that sales lines
-- are not multiplied by the hourly footfall records.
WITH daily_footfall AS (
    SELECT
        observationdate::date AS analysis_date,
        SUM(visitorcount) AS total_visitors,
        COUNT(*) AS recorded_hour_slots,
        COUNT(visitorcount) AS valid_visitor_hour_records
    FROM public.stg_store_footfall
    GROUP BY observationdate::date
),
daily_sales AS (
    SELECT
        transaction_datetime::date AS analysis_date,
        SUM(net_sales_cad) AS daily_net_sales_cad,
        COUNT(DISTINCT transactionid) AS transactions
    FROM public.vw_sales_fact
    WHERE transaction_datetime IS NOT NULL
    GROUP BY transaction_datetime::date
)
SELECT
    f.analysis_date,
    f.total_visitors,
    s.daily_net_sales_cad,
    s.transactions,
    f.recorded_hour_slots,
    f.valid_visitor_hour_records
FROM daily_footfall f
JOIN daily_sales s USING (analysis_date)
ORDER BY f.analysis_date;

-- 6. DAILY FOOTFALL / NET SALES CORRELATION
-- Correlation measures association, not causation.
WITH daily_footfall AS (
    SELECT
        observationdate::date AS analysis_date,
        SUM(visitorcount)::numeric AS total_visitors
    FROM public.stg_store_footfall
    GROUP BY observationdate::date
),
daily_sales AS (
    SELECT
        transaction_datetime::date AS analysis_date,
        SUM(net_sales_cad)::numeric AS daily_net_sales_cad
    FROM public.vw_sales_fact
    WHERE transaction_datetime IS NOT NULL
    GROUP BY transaction_datetime::date
),
paired_days AS (
    SELECT f.analysis_date, f.total_visitors, s.daily_net_sales_cad
    FROM daily_footfall f
    JOIN daily_sales s USING (analysis_date)
    WHERE f.total_visitors IS NOT NULL
      AND s.daily_net_sales_cad IS NOT NULL
)
SELECT
    COUNT(*) AS days_analyzed,
    ROUND(CORR(total_visitors, daily_net_sales_cad)::numeric, 4)
        AS daily_footfall_sales_correlation
FROM paired_days;

-- END OF FOOTFALL ANALYSIS
