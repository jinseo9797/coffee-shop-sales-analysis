-- 월별 매출 변화: 월매출을 날짜 수, 하루 거래 기록 수, 기록당 매출로 나눠 비교
-- 외부 요인 데이터가 없어 증가 원인은 단정할 수 없음
USE CoffeeShopAnalytics;
GO

-- 1) 월별 매출과 일평균 지표, 전월 대비 증감률
WITH monthly AS (
    SELECT DATEFROMPARTS(YEAR(transaction_date), MONTH(transaction_date), 1) AS month_start,
           COUNT(DISTINCT transaction_date) AS observed_days,
           COUNT(*) AS records,
           SUM(transaction_qty * unit_price) AS revenue
    FROM dbo.CoffeeTransactions
    GROUP BY DATEFROMPARTS(YEAR(transaction_date), MONTH(transaction_date), 1)
), metrics AS (
    SELECT month_start, observed_days, records, revenue,
           1.0 * records / observed_days AS records_per_day,
           revenue / observed_days AS revenue_per_day,
           revenue / records AS revenue_per_record
    FROM monthly
)
SELECT month_start, observed_days, records,
       CAST(revenue AS DECIMAL(18,2)) AS revenue,
       CAST(records_per_day AS DECIMAL(18,2)) AS records_per_day,
       CAST(revenue_per_day AS DECIMAL(18,2)) AS revenue_per_day,
       CAST(revenue_per_record AS DECIMAL(18,2)) AS revenue_per_record,
       CAST(100.0 * (revenue / LAG(revenue) OVER (ORDER BY month_start) - 1)
            AS DECIMAL(9,2)) AS mom_revenue_pct,
       CAST(100.0 * (revenue_per_day / LAG(revenue_per_day) OVER (ORDER BY month_start) - 1)
            AS DECIMAL(9,2)) AS mom_daily_revenue_pct,
       CAST(100.0 * (records_per_day / LAG(records_per_day) OVER (ORDER BY month_start) - 1)
            AS DECIMAL(9,2)) AS mom_daily_records_pct
FROM metrics
ORDER BY month_start;

-- 2) 3월·5월 매출 증가분: 매장별
WITH store_monthly AS (
    SELECT DATEFROMPARTS(YEAR(transaction_date), MONTH(transaction_date), 1) AS month_start,
           store_location,
           COUNT(*) AS records,
           SUM(transaction_qty * unit_price) AS revenue
    FROM dbo.CoffeeTransactions
    GROUP BY DATEFROMPARTS(YEAR(transaction_date), MONTH(transaction_date), 1), store_location
), compared AS (
    SELECT month_start, store_location, records, revenue,
           LAG(records) OVER (PARTITION BY store_location ORDER BY month_start) AS prior_records,
           LAG(revenue) OVER (PARTITION BY store_location ORDER BY month_start) AS prior_revenue
    FROM store_monthly
)
SELECT month_start, store_location, records,
       records - prior_records AS record_change,
       CAST(revenue AS DECIMAL(18,2)) AS revenue,
       CAST(revenue - prior_revenue AS DECIMAL(18,2)) AS revenue_change
FROM compared
WHERE month_start IN ('20230301', '20230501')
ORDER BY month_start, revenue_change DESC;

-- 3) 3월·5월 매출 증가분: 카테고리별
WITH category_monthly AS (
    SELECT DATEFROMPARTS(YEAR(transaction_date), MONTH(transaction_date), 1) AS month_start,
           product_category,
           SUM(transaction_qty * unit_price) AS revenue
    FROM dbo.CoffeeTransactions
    GROUP BY DATEFROMPARTS(YEAR(transaction_date), MONTH(transaction_date), 1), product_category
), compared AS (
    SELECT month_start, product_category, revenue,
           LAG(revenue) OVER (PARTITION BY product_category ORDER BY month_start) AS prior_revenue
    FROM category_monthly
)
SELECT month_start, product_category,
       CAST(revenue AS DECIMAL(18,2)) AS revenue,
       CAST(revenue - prior_revenue AS DECIMAL(18,2)) AS revenue_change
FROM compared
WHERE month_start IN ('20230301', '20230501')
ORDER BY month_start, revenue_change DESC;
GO
