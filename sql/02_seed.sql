INSERT INTO categories (name, parent_id) VALUES
    ('Электроника', NULL),
    ('Бытовая техника', NULL),
    ('Аксессуары', NULL);

INSERT INTO categories (name, parent_id)
SELECT t.name, c.category_id
FROM (VALUES
    ('Смартфоны', 'Электроника'),
    ('Ноутбуки', 'Электроника'),
    ('Наушники', 'Электроника'),
    ('Пылесосы', 'Бытовая техника'),
    ('Кофемашины', 'Бытовая техника'),
    ('Чехлы', 'Аксессуары'),
    ('Кабели', 'Аксессуары')
) AS t(name, parent)
JOIN categories c ON c.name = t.parent;

INSERT INTO products (category_id, sku, name, price, stock)
SELECT c.category_id, t.sku, t.name, t.price, t.stock
FROM (VALUES
    ('Смартфоны', 'PHN-001', 'Xiaomi Redmi Note 13 8/256', 24990.00, 40),
    ('Смартфоны', 'PHN-002', 'Samsung Galaxy A55 8/256', 32990.00, 25),
    ('Смартфоны', 'PHN-003', 'Apple iPhone 15 128 ГБ', 79990.00, 12),
    ('Смартфоны', 'PHN-004', 'Google Pixel 8a 128 ГБ', 54990.00, 8),
    ('Ноутбуки', 'LAP-001', 'Lenovo IdeaPad 3 15 8/512', 47990.00, 15),
    ('Ноутбуки', 'LAP-002', 'ASUS Vivobook 16 16/512', 62990.00, 10),
    ('Ноутбуки', 'LAP-003', 'Apple MacBook Air M3 8/256', 119990.00, 5),
    ('Ноутбуки', 'LAP-004', 'Huawei MateBook D16 16/512', 68990.00, 7),
    ('Наушники', 'AUD-001', 'Sony WH-1000XM5', 34990.00, 18),
    ('Наушники', 'AUD-002', 'JBL Tune 520BT', 4990.00, 60),
    ('Наушники', 'AUD-003', 'Apple AirPods 3', 17990.00, 22),
    ('Наушники', 'AUD-004', 'Marshall Major IV', 12990.00, 14),
    ('Пылесосы', 'VAC-001', 'Dyson V15 Detect', 69990.00, 6),
    ('Пылесосы', 'VAC-002', 'Xiaomi Vacuum Cleaner G20', 24990.00, 20),
    ('Пылесосы', 'VAC-003', 'Samsung Jet 75', 37990.00, 9),
    ('Пылесосы', 'VAC-004', 'Bosch BGL6PRO', 18990.00, 16),
    ('Кофемашины', 'COF-001', 'De Longhi Magnifica S', 42990.00, 8),
    ('Кофемашины', 'COF-002', 'Philips 2200 Series', 34990.00, 11),
    ('Кофемашины', 'COF-003', 'Krups EA810', 38990.00, 7),
    ('Кофемашины', 'COF-004', 'Nivona NICR 660', 51990.00, 4),
    ('Чехлы', 'CAS-001', 'Чехол для iPhone 15 силиконовый', 1990.00, 120),
    ('Чехлы', 'CAS-002', 'Чехол для Galaxy A55 прозрачный', 1290.00, 150),
    ('Чехлы', 'CAS-003', 'Чехол для Redmi Note 13', 990.00, 180),
    ('Чехлы', 'CAS-004', 'Чехол для Pixel 8a', 1590.00, 90),
    ('Кабели', 'CBL-001', 'Кабель USB-C 1 м', 690.00, 300),
    ('Кабели', 'CBL-002', 'Кабель Lightning 2 м', 1490.00, 200),
    ('Кабели', 'CBL-003', 'Кабель USB-C 2 м 100 Вт', 1190.00, 250),
    ('Кабели', 'CBL-004', 'Кабель HDMI 2.1 2 м', 1790.00, 160),
    ('Смартфоны', 'PHN-005', 'Realme 12 Pro 8/256', 27990.00, 19),
    ('Ноутбуки', 'LAP-005', 'Acer Aspire 5 16/512', 52990.00, 13),
    ('Наушники', 'AUD-005', 'Huawei FreeBuds 5i', 7990.00, 35),
    ('Кофемашины', 'COF-005', 'Polaris PCM 1516E', 21990.00, 12)
) AS t(category, sku, name, price, stock)
JOIN categories c ON c.name = t.category;

INSERT INTO customers (email, full_name, phone, created_at)
SELECT 'client' || lpad(i::text, 4, '0') || '@mail.ru',
       (ARRAY['Иван', 'Пётр', 'Сергей', 'Алексей', 'Дмитрий',
              'Анна', 'Мария', 'Ольга', 'Елена', 'Татьяна'])[1 + (i - 1) % 10]
           || ' ' ||
       (ARRAY['Иванов', 'Петров', 'Смирнов', 'Кузнецов', 'Соколов', 'Попов',
              'Лебедев', 'Козлов', 'Новиков', 'Морозов', 'Волков', 'Зайцев'])[1 + (i - 1) % 12],
       '+7 9' || lpad((100000000 + i * 7919)::text, 9, '0'),
       timestamptz '2024-10-01 09:00' + (i * interval '1 day')
FROM generate_series(1, 5000) AS i;

INSERT INTO addresses (customer_id, city, street, building, apartment, postal_code, is_default)
SELECT customer_id,
       (ARRAY['Москва', 'Санкт-Петербург', 'Казань', 'Новосибирск',
              'Екатеринбург', 'Нижний Новгород'])[1 + (customer_id - 1) % 6],
       (ARRAY['ул. Ленина', 'ул. Гагарина', 'пр. Мира', 'ул. Советская',
              'ул. Пушкина', 'ул. Кирова'])[1 + (customer_id - 1) % 6],
       ((customer_id * 3) % 120 + 1)::text,
       ((customer_id * 7) % 80 + 1)::text,
       lpad(((customer_id * 137) % 900000 + 100000)::text, 6, '0'),
       true
FROM customers;

INSERT INTO addresses (customer_id, city, street, building, apartment, postal_code, is_default)
SELECT customer_id, 'Москва', 'ул. Тверская',
       ((customer_id * 11) % 90 + 1)::text,
       NULL,
       lpad(((customer_id * 211) % 900000 + 100000)::text, 6, '0'),
       false
FROM customers
WHERE customer_id % 4 = 0;

SELECT setseed(0.42);

WITH generated AS (
    SELECT n,
           1 + floor(random() * 5000)::int AS customer_id,
           random() AS r,
           random() AS r2,
           timestamptz '2025-12-01 00:00' + random() * interval '365 days' AS created_at
    FROM generate_series(1, 60000) AS n
)
INSERT INTO orders (customer_id, address_id, status, created_at, shipped_at)
SELECT g.customer_id,
       (SELECT a.address_id
        FROM addresses a
        WHERE a.customer_id = g.customer_id AND a.is_default),
       CASE WHEN g.r < 0.05 THEN 'new'
            WHEN g.r < 0.30 THEN 'paid'
            WHEN g.r < 0.50 THEN 'shipped'
            WHEN g.r < 0.95 THEN 'delivered'
            ELSE 'cancelled' END,
       g.created_at,
       CASE WHEN g.r >= 0.30 AND g.r < 0.95
            THEN g.created_at + (1 + floor(g.r2 * 3)::int) * interval '1 day' END
FROM generated g;

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id,
       p.product_id,
       1 + ((o.order_id + k) % 3),
       p.price
FROM orders o
CROSS JOIN LATERAL generate_series(1, 1 + (o.order_id % 4)) AS k
JOIN products p ON p.product_id = 1 + ((o.order_id * 13 + k * 7) % 32);

INSERT INTO payments (order_id, amount, method, status, paid_at)
SELECT o.order_id,
       sum(oi.quantity * oi.unit_price),
       (ARRAY['card', 'card', 'card', 'cash', 'transfer'])[1 + (o.order_id % 5)],
       CASE WHEN o.status = 'cancelled' THEN 'refunded'
            WHEN o.status = 'new' THEN 'pending'
            WHEN o.order_id % 17 = 0 THEN 'failed'
            ELSE 'completed' END,
       CASE WHEN o.status IN ('paid', 'shipped', 'delivered') AND o.order_id % 17 <> 0
            THEN o.created_at + interval '10 minutes' END
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY o.order_id, o.status, o.created_at;

INSERT INTO reviews (product_id, customer_id, rating, comment, created_at)
SELECT DISTINCT ON (oi.product_id, o.customer_id)
       oi.product_id,
       o.customer_id,
       1 + (o.order_id * 3) % 5,
       (ARRAY['Хороший товар, рекомендую',
              'Всё пришло вовремя',
              'Качество на уровне',
              'Ожидал большего',
              'Пользуюсь месяц, доволен'])[1 + (o.order_id % 5)],
       o.created_at + interval '7 days'
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'delivered' AND o.order_id % 5 = 0
ORDER BY oi.product_id, o.customer_id, o.created_at;

ANALYZE;
