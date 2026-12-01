CREATE TABLE dim_date (
    date_key   integer PRIMARY KEY,
    full_date  date NOT NULL UNIQUE,
    year       smallint NOT NULL,
    quarter    smallint NOT NULL,
    month      smallint NOT NULL,
    month_name varchar(20) NOT NULL,
    day        smallint NOT NULL,
    weekday    varchar(20) NOT NULL,
    is_weekend boolean NOT NULL
);

INSERT INTO dim_date (date_key, full_date, year, quarter, month, month_name, day, weekday, is_weekend)
SELECT to_char(d, 'YYYYMMDD')::int,
       d::date,
       extract(year FROM d)::smallint,
       extract(quarter FROM d)::smallint,
       extract(month FROM d)::smallint,
       (ARRAY['Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
              'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь'])
           [extract(month FROM d)::int],
       extract(day FROM d)::smallint,
       (ARRAY['Понедельник', 'Вторник', 'Среда', 'Четверг',
              'Пятница', 'Суббота', 'Воскресенье'])
           [extract(isodow FROM d)::int],
       extract(isodow FROM d) IN (6, 7)
FROM generate_series(date '2025-12-01', date '2026-11-30', interval '1 day') AS d;

CREATE TABLE dim_customer (
    customer_key integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id  integer NOT NULL UNIQUE,
    full_name    varchar(120) NOT NULL,
    email        varchar(120) NOT NULL,
    city         varchar(80) NOT NULL
);

INSERT INTO dim_customer (customer_id, full_name, email, city)
SELECT c.customer_id, c.full_name, c.email, a.city
FROM customers c
JOIN addresses a ON a.customer_id = c.customer_id AND a.is_default;

CREATE TABLE dim_product (
    product_key    integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id     integer NOT NULL UNIQUE,
    sku            varchar(20) NOT NULL,
    name           varchar(160) NOT NULL,
    category       varchar(60) NOT NULL,
    category_group varchar(60) NOT NULL,
    price          numeric(10, 2) NOT NULL
);

INSERT INTO dim_product (product_id, sku, name, category, category_group, price)
SELECT p.product_id,
       p.sku,
       p.name,
       c.name,
       coalesce(parent.name, c.name),
       p.price
FROM products p
JOIN categories c ON c.category_id = p.category_id
LEFT JOIN categories parent ON parent.category_id = c.parent_id;

CREATE TABLE fact_sales (
    sales_key    bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    date_key     integer NOT NULL REFERENCES dim_date (date_key),
    customer_key integer NOT NULL REFERENCES dim_customer (customer_key),
    product_key  integer NOT NULL REFERENCES dim_product (product_key),
    order_id     integer NOT NULL,
    quantity     integer NOT NULL,
    unit_price   numeric(10, 2) NOT NULL,
    amount       numeric(12, 2) NOT NULL,
    CONSTRAINT fact_sales_quantity_positive CHECK (quantity > 0),
    CONSTRAINT fact_sales_amount_positive CHECK (amount > 0)
);

INSERT INTO fact_sales (date_key, customer_key, product_key, order_id, quantity, unit_price, amount)
SELECT to_char(o.created_at, 'YYYYMMDD')::int,
       dc.customer_key,
       dp.product_key,
       o.order_id,
       oi.quantity,
       oi.unit_price,
       oi.quantity * oi.unit_price
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN dim_customer dc ON dc.customer_id = o.customer_id
JOIN dim_product dp ON dp.product_id = oi.product_id
WHERE o.status IN ('paid', 'shipped', 'delivered');

CREATE INDEX fact_sales_date_idx ON fact_sales (date_key);
CREATE INDEX fact_sales_customer_idx ON fact_sales (customer_key);
CREATE INDEX fact_sales_product_idx ON fact_sales (product_key);

ANALYZE;

SELECT dd.month_name,
       dp.category_group,
       sum(f.amount) AS revenue,
       count(DISTINCT f.order_id) AS orders
FROM fact_sales f
JOIN dim_date dd ON dd.date_key = f.date_key
JOIN dim_product dp ON dp.product_key = f.product_key
WHERE dd.year = 2026 AND dd.quarter = 4
GROUP BY dd.month, dd.month_name, dp.category_group
ORDER BY dd.month, revenue DESC;
