-- 매장·시간대·상품별 매출
-- 매출 = 수량 × 단가 (할인·환불 미반영). 주문 묶음 ID, 고객 ID, 원가 정보는 없음
USE CoffeeShopAnalytics;
GO

-- 1) 전체 지표
SELECT COUNT(*) AS transaction_records,
       SUM(transaction_qty) AS units_sold,
       CAST(SUM(transaction_qty * unit_price) AS DECIMAL(18,2)) AS revenue,
       CAST(SUM(transaction_qty * unit_price) / COUNT(*) AS DECIMAL(18,2)) AS revenue_per_record
FROM dbo.CoffeeTransactions;

-- 2) 매장별 매출, 기록당 매출, 기록당 수량
SELECT store_location,
       COUNT(*) AS transaction_records,
       SUM(transaction_qty) AS units_sold,
       CAST(SUM(transaction_qty * unit_price) AS DECIMAL(18,2)) AS revenue,
       CAST(SUM(transaction_qty * unit_price) / COUNT(*) AS DECIMAL(18,2)) AS revenue_per_record,
       CAST(1.0 * SUM(transaction_qty) / COUNT(*) AS DECIMAL(18,3)) AS units_per_record
FROM dbo.CoffeeTransactions
GROUP BY store_location
ORDER BY revenue DESC;

-- 3) 매장별 시간대 매출과 매장 안에서의 비중
WITH store_hour AS (
    SELECT store_location,
           DATEPART(HOUR, transaction_time) AS sales_hour,
           COUNT(*) AS transaction_records,
           SUM(transaction_qty * unit_price) AS revenue
    FROM dbo.CoffeeTransactions
    GROUP BY store_location, DATEPART(HOUR, transaction_time)
)
SELECT store_location, sales_hour, transaction_records,
       CAST(revenue AS DECIMAL(18,2)) AS revenue,
       CAST(100.0 * revenue / SUM(revenue) OVER (PARTITION BY store_location)
            AS DECIMAL(9,2)) AS store_revenue_pct
FROM store_hour
ORDER BY store_location, sales_hour;

-- 4) 전체 시간대별 매출 비중
SELECT DATEPART(HOUR, transaction_time) AS sales_hour,
       COUNT(*) AS transaction_records,
       CAST(SUM(transaction_qty * unit_price) AS DECIMAL(18,2)) AS revenue,
       CAST(100.0 * SUM(transaction_qty * unit_price)
            / SUM(SUM(transaction_qty * unit_price)) OVER () AS DECIMAL(9,2)) AS revenue_pct
FROM dbo.CoffeeTransactions
GROUP BY DATEPART(HOUR, transaction_time)
ORDER BY sales_hour;

-- 5) 카테고리별 매출과 비중
WITH category_sales AS (
    SELECT product_category,
           COUNT(*) AS transaction_records,
           SUM(transaction_qty) AS units_sold,
           SUM(transaction_qty * unit_price) AS revenue
    FROM dbo.CoffeeTransactions
    GROUP BY product_category
)
SELECT product_category, transaction_records, units_sold,
       CAST(revenue AS DECIMAL(18,2)) AS revenue,
       CAST(100.0 * revenue / SUM(revenue) OVER () AS DECIMAL(9,2)) AS revenue_share_pct
FROM category_sales
ORDER BY revenue DESC;

-- 6) 매장별 매출 상위 상품 5개
WITH product_revenue AS (
    SELECT store_location, product_detail,
           SUM(transaction_qty * unit_price) AS revenue
    FROM dbo.CoffeeTransactions
    GROUP BY store_location, product_detail
), ranked AS (
    SELECT store_location, product_detail, revenue,
           ROW_NUMBER() OVER (PARTITION BY store_location
                              ORDER BY revenue DESC, product_detail) AS revenue_rank
    FROM product_revenue
)
SELECT store_location, revenue_rank, product_detail,
       CAST(revenue AS DECIMAL(18,2)) AS revenue
FROM ranked
WHERE revenue_rank <= 5
ORDER BY store_location, revenue_rank;

-- 7) 일별 매출
SELECT transaction_date,
       COUNT(*) AS transaction_records,
       SUM(transaction_qty) AS units_sold,
       CAST(SUM(transaction_qty * unit_price) AS DECIMAL(18,2)) AS revenue
FROM dbo.CoffeeTransactions
GROUP BY transaction_date
ORDER BY transaction_date;
GO
