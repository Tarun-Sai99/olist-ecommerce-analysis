/*
  Step 4: the questions this project answers. SQL Server (T-SQL).

  Select one block and press Execute to run only that block, or run the whole
  file to get all ten results. Saved results are in outputs\sql.
*/
USE OlistAnalysis;
GO

-- 01_headline: the whole dataset in one row
SELECT COUNT(*)                                                   AS orders,
       SUM(revenue)                                               AS revenue,
       CAST(SUM(revenue) / COUNT(*) AS decimal(10, 2))            AS revenue_per_order,
       COUNT(DISTINCT customer_unique_id)                         AS customers,
       COUNT(is_late)                                             AS delivered_orders,
       SUM(is_late)                                               AS late_orders,
       CAST(100.0 * SUM(is_late) / COUNT(is_late) AS decimal(5, 2)) AS late_pct,
       CAST(AVG(1.0 * review_score) AS decimal(4, 3))             AS avg_review
FROM dbo.v_orders;
GO

-- 02_monthly: how did revenue and lateness develop?
-- 2016 and September 2018 onwards hold only a few orders, so they are left out.
WITH monthly AS (
    SELECT order_month,
           COUNT(*)                              AS orders,
           SUM(revenue)                          AS revenue,
           100.0 * SUM(is_late) / COUNT(is_late) AS late_pct,
           AVG(1.0 * review_score)               AS avg_review
    FROM dbo.v_orders
    WHERE order_month BETWEEN '2017-01' AND '2018-08'
    GROUP BY order_month
)
SELECT order_month,
       orders,
       revenue,
       CAST(revenue / orders AS decimal(10, 2)) AS revenue_per_order,
       CAST(100.0 * (revenue / LAG(revenue) OVER (ORDER BY order_month) - 1) AS decimal(6, 1)) AS revenue_growth_pct,
       CAST(late_pct AS decimal(5, 2))          AS late_pct,
       CAST(avg_review AS decimal(4, 3))        AS avg_review
FROM monthly
ORDER BY order_month;
GO

-- 03_growth_drivers: did revenue grow because of more orders or bigger orders?
-- Compares January to August in both years.
WITH y AS (
    SELECT YEAR(order_date)                       AS order_year,
           COUNT(*)                               AS orders,
           SUM(revenue)                           AS revenue,
           1.0 * SUM(revenue) / COUNT(*)          AS per_order
    FROM dbo.v_orders
    WHERE order_month BETWEEN '2017-01' AND '2018-08'
      AND MONTH(order_date) <= 8
    GROUP BY YEAR(order_date)
)
SELECT a.revenue                                                          AS revenue_2017,
       b.revenue                                                          AS revenue_2018,
       b.revenue - a.revenue                                              AS growth,
       CAST((b.orders - a.orders) * a.per_order AS decimal(12, 2))        AS from_more_orders,
       CAST((b.per_order - a.per_order) * b.orders AS decimal(12, 2))     AS from_bigger_orders
FROM y a
JOIN y b ON a.order_year = 2017 AND b.order_year = 2018;
GO

-- 04_categories: which product categories bring in the money?
WITH c AS (
    SELECT category,
           COUNT(DISTINCT order_id) AS orders,
           SUM(price)               AS revenue,
           AVG(price)               AS avg_item_price
    FROM dbo.v_order_items
    GROUP BY category
)
SELECT category,
       orders,
       revenue,
       CAST(avg_item_price AS decimal(10, 2))                        AS avg_item_price,
       CAST(100.0 * revenue / SUM(revenue) OVER () AS decimal(5, 2)) AS revenue_pct,
       CAST(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC, category ROWS UNBOUNDED PRECEDING)
            / SUM(revenue) OVER () AS decimal(5, 2))                 AS running_pct
FROM c
ORDER BY revenue DESC, category;
GO

-- 05_states: where are the customers, and where are deliveries late?
SELECT state,
       COUNT(*)                                                     AS orders,
       SUM(revenue)                                                 AS revenue,
       CAST(AVG(1.0 * delivery_days) AS decimal(5, 1))              AS avg_delivery_days,
       SUM(is_late)                                                 AS late_orders,
       CAST(100.0 * SUM(is_late) / COUNT(is_late) AS decimal(5, 2)) AS late_pct,
       CAST(AVG(1.0 * review_score) AS decimal(4, 3))               AS avg_review
FROM dbo.v_orders
GROUP BY state
ORDER BY revenue DESC;
GO

-- 06_late_vs_reviews: how does the review change with lateness?
SELECT g.delivery,
       COUNT(*)                                                      AS orders,
       CAST(AVG(1.0 * v.review_score) AS decimal(4, 3))              AS avg_review,
       CAST(100.0 * SUM(CASE WHEN v.review_score <= 2 THEN 1 ELSE 0 END)
            / COUNT(v.review_score) AS decimal(5, 1))                AS bad_review_pct,
       CAST(100.0 * AVG(1.0 * v.reviewed_before_delivery) AS decimal(5, 1)) AS reviewed_before_delivery_pct
FROM dbo.v_orders v
CROSS APPLY (SELECT CASE WHEN v.days_late < -7 THEN '1. More than 7 days early'
                         WHEN v.days_late < 0  THEN '2. 1 to 7 days early'
                         WHEN v.days_late = 0  THEN '3. On the promised day'
                         WHEN v.days_late <= 3 THEN '4. 1 to 3 days late'
                         WHEN v.days_late <= 7 THEN '5. 4 to 7 days late'
                         ELSE '6. More than 7 days late' END AS delivery) g
WHERE v.is_late IS NOT NULL
GROUP BY g.delivery
ORDER BY g.delivery;
GO

-- 07_repeat_customers: how many customers come back?
WITH t AS (
    SELECT CASE WHEN orders = 1 THEN 'Bought once' ELSE 'Bought again' END AS customer_type,
           revenue
    FROM dbo.v_customers
)
SELECT customer_type,
       COUNT(*)                                                               AS customers,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS decimal(5, 2))        AS customer_pct,
       SUM(revenue)                                                           AS revenue,
       CAST(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER () AS decimal(5, 2)) AS revenue_pct
FROM t
GROUP BY customer_type
ORDER BY customers DESC;
GO

-- 08_repeat_after_late_first_order: does a late first order keep people away?
-- Every customer gets the same 180 days to come back, so customers who joined
-- early have no advantage.
WITH numbered AS (
    SELECT is_late,
           order_date,
           ROW_NUMBER()     OVER (PARTITION BY customer_unique_id ORDER BY order_date, order_id) AS n,
           LEAD(order_date) OVER (PARTITION BY customer_unique_id ORDER BY order_date, order_id) AS next_date
    FROM dbo.v_orders
),
first_orders AS (
    SELECT CASE is_late WHEN 1 THEN 'First order late' ELSE 'First order on time' END AS first_order,
           CASE WHEN DATEDIFF(day, order_date, next_date) BETWEEN 1 AND 180 THEN 1 ELSE 0 END AS came_back
    FROM numbered
    WHERE n = 1
      AND is_late IS NOT NULL
      AND order_date BETWEEN '20170101' AND '20180301'
)
SELECT first_order,
       COUNT(*)                                                AS customers,
       SUM(came_back)                                          AS came_back,
       CAST(100.0 * SUM(came_back) / COUNT(*) AS decimal(5, 2)) AS came_back_pct
FROM first_orders
GROUP BY first_order
ORDER BY customers DESC;
GO

-- 09_sellers_with_most_late_orders: who should Olist talk to first?
-- An order can have several sellers; each of them is counted once per order.
WITH seller_orders AS (
    SELECT DISTINCT seller_id, seller_state, order_id
    FROM dbo.v_order_items
)
SELECT TOP (20)
       s.seller_id,
       s.seller_state,
       COUNT(*)                                                AS delivered_orders,
       SUM(o.is_late)                                          AS late_orders,
       CAST(100.0 * SUM(o.is_late) / COUNT(*) AS decimal(5, 1)) AS late_pct,
       CAST(AVG(1.0 * o.review_score) AS decimal(4, 2))        AS avg_review
FROM seller_orders s
JOIN dbo.v_orders o ON o.order_id = s.order_id
WHERE o.is_late IS NOT NULL
GROUP BY s.seller_id, s.seller_state
HAVING COUNT(*) >= 100
ORDER BY late_orders DESC, s.seller_id;
GO

-- 10_customer_groups: the groups found in the Colab notebook, with SQL's own totals
SELECT segment,
       COUNT(*)                                                               AS customers,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS decimal(5, 2))        AS customer_pct,
       SUM(revenue)                                                           AS revenue,
       CAST(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER () AS decimal(5, 2)) AS revenue_pct
FROM dbo.v_customers
GROUP BY segment
ORDER BY revenue DESC;
GO
