-- 1. CTE: топ-5 товаров по выручке и их доля в общей выручке
WITH product_sales AS (
    SELECT oi.product_id,
           sum(oi.quantity) AS units,
           sum(oi.quantity * oi.unit_price) AS revenue
    FROM order_items oi
    JOIN orders o ON o.order_id = oi.order_id
    WHERE o.status IN ('paid', 'shipped', 'delivered')
    GROUP BY oi.product_id
),
grand_total AS (
    SELECT sum(revenue) AS revenue
    FROM product_sales
)
SELECT p.name,
       c.name AS category,
       ps.units,
       ps.revenue,
       round(ps.revenue / gt.revenue * 100, 1) AS share_percent
FROM product_sales ps
JOIN products p ON p.product_id = ps.product_id
JOIN categories c ON c.category_id = p.category_id
CROSS JOIN grand_total gt
ORDER BY ps.revenue DESC
LIMIT 5;

-- 2. JOIN: клиенты, их заказы, позиции и статус оплаты
SELECT cu.customer_id,
       cu.full_name,
       cu.email,
       count(DISTINCT o.order_id) AS orders_count,
       sum(oi.quantity) AS items_count,
       sum(oi.quantity * oi.unit_price) AS total_amount,
       count(DISTINCT o.order_id) FILTER (WHERE pay.status = 'completed') AS paid_orders,
       count(DISTINCT o.order_id) FILTER (WHERE pay.status = 'failed') AS failed_orders
FROM customers cu
JOIN orders o ON o.customer_id = cu.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
LEFT JOIN payments pay ON pay.order_id = o.order_id
WHERE o.status <> 'cancelled'
GROUP BY cu.customer_id, cu.full_name, cu.email
ORDER BY total_amount DESC
LIMIT 15;

-- 3. Оконные функции: выручка по категориям и месяцам
WITH monthly AS (
    SELECT c.name AS category,
           date_trunc('month', o.created_at)::date AS month,
           sum(oi.quantity * oi.unit_price) AS revenue
    FROM order_items oi
    JOIN orders o ON o.order_id = oi.order_id
    JOIN products p ON p.product_id = oi.product_id
    JOIN categories c ON c.category_id = p.category_id
    WHERE o.status IN ('paid', 'shipped', 'delivered')
    GROUP BY c.name, date_trunc('month', o.created_at)
)
SELECT category,
       month,
       revenue,
       rank() OVER (PARTITION BY month ORDER BY revenue DESC) AS place_in_month,
       lag(revenue) OVER (PARTITION BY category ORDER BY month) AS prev_month,
       round(100.0 * (revenue - lag(revenue) OVER (PARTITION BY category ORDER BY month))
             / nullif(lag(revenue) OVER (PARTITION BY category ORDER BY month), 0), 1) AS growth_percent,
       sum(revenue) OVER (PARTITION BY category ORDER BY month
                          ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total
FROM monthly
ORDER BY month DESC, place_in_month;
