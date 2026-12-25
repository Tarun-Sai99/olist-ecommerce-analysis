/*
  Step 3: create the views that hold the business rules.

  Revenue = item prices, without freight, for orders that were not cancelled
            or unavailable.
  Late    = delivered on a later calendar day than promised. promised_at is
            always midnight, so comparing exact times would wrongly count a
            parcel that arrives on the promised day.
*/
USE OlistAnalysis;
GO

CREATE OR ALTER VIEW dbo.v_orders AS
WITH item_totals AS (
    SELECT order_id,
           COUNT(*)     AS items,
           SUM(price)   AS revenue,
           SUM(freight) AS freight
    FROM dbo.order_items
    GROUP BY order_id
)
SELECT o.order_id,
       c.customer_unique_id,
       c.state,
       o.status,
       CAST(o.purchased_at AS date)          AS order_date,
       CONVERT(char(7), o.purchased_at, 126) AS order_month,        -- 2017-11
       COALESCE(t.items, 0)                  AS items,
       COALESCE(t.revenue, 0)                AS revenue,
       COALESCE(t.freight, 0)                AS freight,
       DATEDIFF(day, o.purchased_at, d.arrived_at)  AS delivery_days,
       DATEDIFF(day, o.purchased_at, o.promised_at) AS promised_days,
       DATEDIFF(day, o.promised_at, d.arrived_at)   AS days_late,   -- negative means early
       CASE WHEN d.arrived_at IS NULL THEN NULL
            WHEN DATEDIFF(day, o.promised_at, d.arrived_at) > 0 THEN 1
            ELSE 0 END                       AS is_late,
       r.score                               AS review_score,
       CASE WHEN d.arrived_at IS NULL OR r.answered_at IS NULL THEN NULL
            WHEN r.answered_at < d.arrived_at THEN 1
            ELSE 0 END                       AS reviewed_before_delivery
FROM dbo.orders o
JOIN dbo.customers c      ON c.customer_id = o.customer_id
LEFT JOIN item_totals t   ON t.order_id = o.order_id
LEFT JOIN dbo.reviews r   ON r.order_id = o.order_id
-- Use the delivery date only when the order really counts as delivered.
CROSS APPLY (SELECT CASE WHEN o.status = 'delivered' THEN o.delivered_at END AS arrived_at) d
WHERE o.status NOT IN ('canceled', 'unavailable');
GO

CREATE OR ALTER VIEW dbo.v_order_items AS
SELECT i.order_id,
       i.item_number,
       i.product_id,
       i.seller_id,
       p.category,
       s.state AS seller_state,
       i.price,
       i.freight
FROM dbo.order_items i
JOIN dbo.orders o   ON o.order_id = i.order_id
JOIN dbo.products p ON p.product_id = i.product_id
JOIN dbo.sellers s  ON s.seller_id = i.seller_id
WHERE o.status NOT IN ('canceled', 'unavailable');
GO

CREATE OR ALTER VIEW dbo.v_customers AS
SELECT v.customer_unique_id,
       COUNT(*)          AS orders,
       SUM(v.items)      AS items,
       SUM(v.revenue)    AS revenue,
       MIN(v.order_date) AS first_order_date,
       MAX(v.order_date) AS last_order_date,
       COALESCE(MAX(s.segment), 'No spend recorded') AS segment
FROM dbo.v_orders v
LEFT JOIN dbo.customer_segments s ON s.customer_unique_id = v.customer_unique_id
GROUP BY v.customer_unique_id;
GO
PRINT 'Views created. Next: 04_analysis.sql';
