-- Скрипт выполняется на базе после 01_schema.sql и 02_seed.sql.
-- Шаг 1. Точечный запрос до индексов: последние заказы клиента
EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, created_at, status
FROM orders
WHERE customer_id = 1234
ORDER BY created_at DESC
LIMIT 20;

-- Шаг 2. Выручка по товарам одной категории до индексов
EXPLAIN (ANALYZE, BUFFERS)
SELECT p.name, sum(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
WHERE p.category_id = 8
GROUP BY p.name
ORDER BY revenue DESC;

-- Шаг 3. Индексы под найденные узкие места
CREATE INDEX orders_customer_created_idx ON orders (customer_id, created_at DESC);
CREATE INDEX orders_created_at_idx ON orders (created_at);
CREATE INDEX order_items_product_idx ON order_items (product_id);
CREATE INDEX payments_order_id_idx ON payments (order_id);
ANALYZE;

-- Шаг 4. Тот же точечный запрос после индекса
EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, created_at, status
FROM orders
WHERE customer_id = 1234
ORDER BY created_at DESC
LIMIT 20;

-- Шаг 5. Тот же запрос по категории после индекса
EXPLAIN (ANALYZE, BUFFERS)
SELECT p.name, sum(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
WHERE p.category_id = 8
GROUP BY p.name
ORDER BY revenue DESC;

-- Шаг 6. Тяжёлый отчёт по всем клиентам: индексы не помогают, нужны все строки
EXPLAIN (ANALYZE, BUFFERS)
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

-- Шаг 7. Предварительная агрегация в материализованном представлении
CREATE MATERIALIZED VIEW customer_sales AS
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
GROUP BY cu.customer_id, cu.full_name, cu.email;

CREATE UNIQUE INDEX customer_sales_pk ON customer_sales (customer_id);
CREATE INDEX customer_sales_total_idx ON customer_sales (total_amount DESC);
ANALYZE customer_sales;

-- Шаг 8. Тот же отчёт по готовой витрине
EXPLAIN (ANALYZE, BUFFERS)
SELECT customer_id, full_name, email, orders_count, items_count,
       total_amount, paid_orders, failed_orders
FROM customer_sales
ORDER BY total_amount DESC
LIMIT 15;
