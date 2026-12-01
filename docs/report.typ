#set page(paper: "a4", margin: (x: 2cm, y: 2cm), numbering: "1")
#set text(font: "Liberation Serif", size: 12pt, lang: "ru")
#set par(first-line-indent: 1cm, justify: true, spacing: 1.05em)
#set heading(numbering: "1.")
#show heading: it => {
  set text(size: 14pt, weight: "bold")
  it
}
#show raw: set text(font: "DejaVu Sans Mono")
#show raw.where(block: true): set text(size: 7.5pt)
#show raw.where(block: true): it => block(
  width: 100%, fill: luma(247), inset: 7pt, radius: 2pt,
  above: 0.7em, below: 0.7em, it,
)
#show figure.caption: set text(size: 10pt)
#set table(stroke: 0.5pt, inset: 4pt)

#align(center)[
  #text(size: 16pt, weight: "bold")[Проектирование базы данных интернет-магазина]
  #v(0.4em)
  Практическое задание по дисциплине «Базы данных»
  #v(0.4em)
  Выполнил: Терехов Максим
  #v(0.4em)
  #text(size: 11pt)[PostgreSQL 18]
]

#v(1.2em)

= Предметная область

Проект описывает интернет-магазин электроники. В магазине есть клиенты с адресами доставки, каталог товаров с категориями, заказы с позициями, платежи и отзывы покупателей.

#figure(
  image("../erd/erd.png", width: 100%),
  caption: [ER-диаграмма: 8 сущностей, 10 внешних ключей],
)

В модели восемь сущностей. Клиент может иметь несколько адресов, но один из них помечен как основной. Товар относится к категории, у категории может быть родительская категория. Заказ состоит из позиций, каждая позиция ссылается на товар. К заказу привязан платёж. Отзыв ставит клиент конкретному товару, не больше одного раза.

#figure(
  table(
    columns: (2.6fr, 5.2fr, 3.2fr),
    align: (left, left, left),
    [*Сущность*], [*Что хранит*], [*Связи*],
    [customers], [email, ФИО, телефон, дата регистрации], [1:N к адресам, заказам, отзывам],
    [addresses], [город, улица, дом, квартира, индекс, признак основного], [N:1 к customers],
    [categories], [название, ссылка на родителя], [1:N к товарам, 1:N к подкатегориям],
    [products], [артикул, название, цена, остаток, активность], [N:1 к categories, 1:N к позициям],
    [orders], [клиент, адрес, статус, дата создания, дата отправки], [N:1 к customers и addresses],
    [order_items], [заказ, товар, количество, цена на момент покупки], [N:1 к orders и products],
    [payments], [сумма, способ, статус, дата оплаты], [N:1 к orders],
    [reviews], [оценка 1..5, комментарий, дата], [N:1 к products и customers],
  ),
  caption: [Сущности базы],
)


Связи читаются так. Один клиент имеет много адресов и много заказов, один заказ содержит много позиций, один товар встречается во многих позициях. Категории образуют дерево: у семи подкатегорий есть родитель из трёх верхних категорий. Платёж привязан к заказу, отзыв к паре «товар и клиент».

= Нормализация

== Исходная таблица

Сначала я представил данные одной таблицей, как они выглядели бы в выгрузке из Excel. В одной строке лежал весь заказ, а товары перечислялись в одной ячейке.

```
order_id | date       | customer    | email        | address         | items
1001     | 2026-03-14 | Иван Петров | ivan@mail.ru | Москва, Ленина 12 | ASUS 1 x 62990; HDMI 2 x 1790
```

К такой таблице есть три претензии: в ячейке `items` лежит список, данные клиента и адрес повторяются в каждом заказе, характеристики товара и категория дублируются во всех строках.

== Первая нормальная форма

Требование 1НФ: в каждой ячейке одно значение, повторяющихся групп нет. Список товаров я разбил на отдельные строки и получил таблицу позиций с составным ключом `(order_id, line_no)`:

```
order_id | line_no | product_name | product_price | quantity | customer | email | address
1001     | 1       | Ноутбук ASUS  | 62990         | 1        | Иван ... | ...   | ...
1001     | 2       | Кабель HDMI   | 1790          | 2        | Иван ... | ...   | ...
```

Теперь каждая строка описывает одну позицию, а ключ однозначно определяет строку.

== Вторая нормальная форма

Требование 2НФ: неключевой атрибут зависит от всего ключа, а не от его части. В таблице выше `product_name`, `product_price` и категория зависят только от товара, а не от заказа. Я вынес их в отдельную таблицу `products` со своим ключом `product_id`. В позиции остались `quantity` и `unit_price`, они относятся к паре «заказ и товар».

== Третья нормальная форма

Требование 3НФ: нет транзитивных зависимостей. ФИО, email и телефон зависят от клиента, а не от заказа, поэтому они переехали в `customers`. Адрес тоже относится к клиенту, причём адресов может быть несколько, поэтому появилась таблица `addresses`. Название категории и её родитель зависят от категории, а не от товара, отсюда таблицы `categories` и ссылка `products.category_id`.

После трёх шагов получилось восемь таблиц: `customers`, `addresses`, `categories`, `products`, `orders`, `order_items`, `payments`, `reviews`. Повторов нет, каждый факт хранится в одном месте.

Отдельно про цену в позиции заказа. Формально `unit_price` можно было бы не хранить и брать из `products.price`, но тогда старые заказы менялись бы вместе с прайсом. Цена на момент покупки это отдельный факт, поэтому она осталась в `order_items`. Это осознанное отступление, а не ошибка нормализации.

= Ограничения целостности

Ключи заданы через `PRIMARY KEY`, связи через `FOREIGN KEY` с разным поведением при удалении. Позиции, платежи и отзывы удаляются вместе с родителем (`ON DELETE CASCADE`), а клиента или товар, на которые есть ссылки, удалить нельзя (`ON DELETE RESTRICT`).

Кроме ключей в схеме есть проверки:

#figure(
  table(
    columns: (3.5fr, 7fr),
    align: (left, left),
    [*Ограничение*], [*Где и зачем*],
    [`UNIQUE`], [email клиента и артикул товара, пара «заказ и товар» в позициях, пара «товар и клиент» в отзывах],
    [`CHECK (price > 0)`], [цена товара и сумма платежа не могут быть нулевыми или отрицательными],
    [`CHECK (quantity > 0)`], [в заказе не бывает нулевого количества],
    [`CHECK (stock >= 0)`], [остаток не уходит в минус],
    [`CHECK (rating BETWEEN 1 AND 5)`], [оценка в отзыве только от 1 до 5],
    [`CHECK (status IN (...))`], [статусы заказа и платежа ограничены списком],
    [`CHECK (shipped_at >= created_at)`], [заказ нельзя отправить раньше, чем он создан],
    [`CHECK (postal_code ~ '^[0-9]{6}$')`], [индекс из шести цифр],
    [частичный уникальный индекс], [у клиента только один адрес с `is_default = true`],
  ),
  caption: [Ограничения в схеме],
)

Полный скрипт создания таблиц лежит в `sql/01_schema.sql`. Наполнение тестовыми данными в `sql/02_seed.sql`: 5000 клиентов, 6250 адресов, 32 товара, 60 000 заказов, 150 000 позиций, 60 000 платежей и 12 738 отзывов.

= Запросы

== Запрос с CTE

Первый запрос показывает пять товаров с самой большой выручкой и их долю в общей выручке. Внутри два общих табличных выражения: `product_sales` считает выручку по каждому товару, `grand_total` суммирует её по всем товарам. Основной запрос соединяет результат с каталогом и делит выручку товара на общую.

```sql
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
    SELECT sum(revenue) AS revenue FROM product_sales
)
SELECT p.name, c.name AS category, ps.units, ps.revenue,
       round(ps.revenue / gt.revenue * 100, 1) AS share_percent
FROM product_sales ps
JOIN products p ON p.product_id = ps.product_id
JOIN categories c ON c.category_id = p.category_id
CROSS JOIN grand_total gt
ORDER BY ps.revenue DESC
LIMIT 5;
```

#figure(
  table(
    columns: (4.2fr, 2fr, 1.3fr, 2.2fr, 1.5fr),
    align: (left, left, right, right, right),
    [*Товар*], [*Категория*], [*Штук*], [*Выручка, ₽*], [*Доля, %*],
    [Apple MacBook Air M3 8/256], [Ноутбуки], [13 488], [1 618 425 120], [17,7],
    [Dyson V15 Detect], [Пылесосы], [13 511], [945 634 890], [10,3],
    [Apple iPhone 15 128 ГБ], [Смартфоны], [10 130], [810 298 700], [8,9],
    [Google Pixel 8a 128 ГБ], [Смартфоны], [13 518], [743 354 820], [8,1],
    [ASUS Vivobook 16 16/512], [Ноутбуки], [10 158], [639 852 420], [7,0],
  ),
  caption: [Результат запроса с CTE],
)

#figure(
  image("../screenshots/cte.png", width: 92%),
  caption: [Выполнение запроса в psql],
)

== Запрос с JOIN

Второй запрос собирает сводку по клиентам: сколько заказов, сколько товаров, на какую сумму, сколько заказов оплачено и сколько платежей не прошло. Здесь четыре таблицы. `customers`, `orders` и `order_items` соединены внутренним соединением, потому что заказы без позиций и клиенты без заказов в отчёт не нужны. `payments` подключён левым соединением: платёж может отсутствовать, и такой заказ должен остаться в выборке со значением `NULL`.

```sql
SELECT cu.customer_id, cu.full_name, cu.email,
       count(DISTINCT o.order_id) AS orders_count,
       sum(oi.quantity) AS items_count,
       sum(oi.quantity * oi.unit_price) AS total_amount,
       count(DISTINCT o.order_id)
           FILTER (WHERE pay.status = 'completed') AS paid_orders,
       count(DISTINCT o.order_id)
           FILTER (WHERE pay.status = 'failed') AS failed_orders
FROM customers cu
JOIN orders o ON o.customer_id = cu.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
LEFT JOIN payments pay ON pay.order_id = o.order_id
WHERE o.status <> 'cancelled'
GROUP BY cu.customer_id, cu.full_name, cu.email
ORDER BY total_amount DESC
LIMIT 15;
```

Первые строки результата:

#figure(
  table(
    columns: (0.9fr, 2.6fr, 3.3fr, 1.2fr, 1.4fr, 2fr),
    align: (right, left, left, right, right, right),
    [*ID*], [*Клиент*], [*Email*], [*Заказов*], [*Товаров*], [*Сумма, ₽*],
    [3006], [Анна Попов], [`client3006@mail.ru`], [24], [137], [5 634 830],
    [350], [Татьяна Петров], [`client0350@mail.ru`], [20], [126], [4 843 640],
    [2224], [Алексей Кузнецов], [`client2224@mail.ru`], [22], [124], [4 792 560],
    [1885], [Дмитрий Иванов], [`client1885@mail.ru`], [19], [122], [4 662 580],
    [4157], [Мария Соколов], [`client4157@mail.ru`], [20], [118], [4 585 020],
  ),
  caption: [Топ клиентов по сумме покупок],
)

== Запрос с оконными функциями

Третий запрос считает выручку по категориям и месяцам и добавляет к каждой строке три оконных значения:

- `rank()` делит места категорий внутри месяца по выручке;
- `lag()` подставляет выручку этой же категории за прошлый месяц;
- `sum() OVER` накапливает выручку категории с начала года.

```sql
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
SELECT category, month, revenue,
       rank() OVER (PARTITION BY month ORDER BY revenue DESC) AS place_in_month,
       lag(revenue) OVER (PARTITION BY category ORDER BY month) AS prev_month,
       round(100.0 * (revenue - lag(revenue) OVER
             (PARTITION BY category ORDER BY month))
             / nullif(lag(revenue) OVER
             (PARTITION BY category ORDER BY month), 0), 1) AS growth_percent,
       sum(revenue) OVER (PARTITION BY category ORDER BY month
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total
FROM monthly
ORDER BY month DESC, place_in_month;
```

#figure(
  table(
    columns: (2.1fr, 1.6fr, 2fr, 1.1fr, 2.1fr, 1.2fr, 2.6fr),
    align: (left, left, right, right, right, right, right),
    [*Категория*], [*Месяц*], [*Выручка, ₽*], [*Место*], [*Прошлый месяц*], [*Рост, %*], [*Накопительно*],
    [Ноутбуки], [2026-11], [250 903 530], [1], [276 857 900], [-9,4], [3 173 380 750],
    [Смартфоны], [2026-11], [160 952 970], [2], [163 613 100], [-1,6], [1 955 397 510],
    [Кофемашины], [2026-11], [146 152 190], [3], [155 894 550], [-6,2], [1 786 971 720],
    [Пылесосы], [2026-11], [121 968 610], [4], [131 404 520], [-7,2], [1 480 252 840],
    [Наушники], [2026-11], [53 125 010], [5], [55 052 810], [-3,5], [653 469 340],
    [Чехлы], [2026-11], [4 622 110], [6], [4 563 500], [1,3], [54 133 660],
    [Кабели], [2026-11], [3 337 970], [7], [3 387 170], [-1,5], [40 528 470],
  ),
  caption: [Выручка категорий за ноябрь 2026],
)

По ноябрю видно, что все крупные категории просели к октябрю, а аксессуары выросли. Накопительная сумма показывает, что за год лидируют ноутбуки и смартфоны.

= Производительность

Для анализа я выбрал второй запрос, сводку по клиентам. Он читает все заказы и все позиции, поэтому план выполнения показателен.

== План до оптимизации

`EXPLAIN (ANALYZE, BUFFERS)` показывает четыре последовательных чтения таблиц: `order_items` (150 000 строк), `orders` (56 966 строк после фильтра), `payments` (60 000) и `customers` (5000). Соединения идут через хеш-таблицы, затем следует сортировка 142 393 строк, и она не помещается в память: `Sort Method: external merge Disk: 11856kB`. Время выполнения 703 мс.

#figure(
  image("../screenshots/explain.png", width: 98%),
  caption: [Планы до и после оптимизации],
)

== Индексы

Первым делом я проверил точечный запрос: последние 20 заказов одного клиента.

```sql
SELECT order_id, created_at, status
FROM orders
WHERE customer_id = 1234
ORDER BY created_at DESC
LIMIT 20;
```

Без индекса база читает всю таблицу заказов и сортирует её, время 3,4 мс. После индекса `orders (customer_id, created_at DESC)` планировщик делает поиск по индексу и читает только нужные строки, время 0,2 мс. Индекс сразу закрывает и фильтр, и сортировку, поэтому `Sort` из плана исчезает.

Для сводки по клиентам индексы не помогли. После создания индексов по `orders`, `order_items` и `payments` план остался прежним, 703 мс. Причина в том, что отчёт читает почти все строки: индексу пришлось бы вернуть 142 тысячи записей, и последовательное чтение всё равно дешевле. Индекс ускоряет поиск малой доли таблицы, а не полный проход.

== Материализованное представление

Раз запрос отчётный и выполняется часто, я вынес агрегацию в материализованное представление `customer_sales`. Оно хранит готовую сводку по 5000 клиентам и обновляется по расписанию.

```sql
CREATE MATERIALIZED VIEW customer_sales AS
SELECT cu.customer_id, cu.full_name, cu.email,
       count(DISTINCT o.order_id) AS orders_count,
       sum(oi.quantity) AS items_count,
       sum(oi.quantity * oi.unit_price) AS total_amount,
       count(DISTINCT o.order_id)
           FILTER (WHERE pay.status = 'completed') AS paid_orders,
       count(DISTINCT o.order_id)
           FILTER (WHERE pay.status = 'failed') AS failed_orders
FROM customers cu
JOIN orders o ON o.customer_id = cu.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
LEFT JOIN payments pay ON pay.order_id = o.order_id
WHERE o.status <> 'cancelled'
GROUP BY cu.customer_id, cu.full_name, cu.email;

CREATE UNIQUE INDEX customer_sales_pk ON customer_sales (customer_id);
CREATE INDEX customer_sales_total_idx ON customer_sales (total_amount DESC);
```

Тот же отчёт по готовой витрине выполняется за 0,07 мс: индекс по `total_amount` отдаёт 15 строк и сортировка не нужна. Обновление витрины:

```sql
REFRESH MATERIALIZED VIEW CONCURRENTLY customer_sales;
```

#figure(
  table(
    columns: (7fr, 2fr),
    align: (left, right),
    [*Запрос*], [*Время*],
    [Последние заказы клиента, без индекса], [3,4 мс],
    [Последние заказы клиента, с индексом], [0,2 мс],
    [Сводка по клиентам, без индексов], [703 мс],
    [Сводка по клиентам, с индексами], [703 мс],
    [Сводка по клиентам через витрину], [0,07 мс],
  ),
  caption: [Результаты замеров],
)

Вывод: для точечных запросов нужен индекс под условие и сортировку, для отчётов по всей таблице правильнее считать агрегат заранее. Один универсальный приём не работает, выбор зависит от того, какую долю таблицы читает запрос.

= Схема «звезда»

Аналитическую модель я собрал как «звезду» с одной таблицей фактов и тремя измерениями.

#figure(
  image("star.png", width: 72%),
  caption: [Схема «звезда» для продаж],
)

`fact_sales` хранит позиции оплаченных заказов, то есть одна строка это один товар в одном заказе. Гранулярность самая мелкая, из неё можно собрать любую сумму. В таблице 135 228 строк.

`dim_date` содержит календарь на год: день, месяц, квартал, день недели и признак выходного. `dim_customer` хранит клиента и город, `dim_product` хранит товар вместе с категорией и родительской группой.

Категорию я оставил внутри `dim_product`, а не вынес в отдельное измерение. Категорий десять, они меняются редко, и лишнее соединение в каждом запросе не нужно. Если бы категорий стало много и появилась иерархия глубже двух уровней, это была бы уже «снежинка» с отдельным `dim_category`.

Запрос к витрине за четвёртый квартал:

```sql
SELECT dd.month_name, dp.category_group,
       sum(f.amount) AS revenue,
       count(DISTINCT f.order_id) AS orders
FROM fact_sales f
JOIN dim_date dd ON dd.date_key = f.date_key
JOIN dim_product dp ON dp.product_key = f.product_key
WHERE dd.year = 2026 AND dd.quarter = 4
GROUP BY dd.month, dd.month_name, dp.category_group
ORDER BY dd.month, revenue DESC;
```

#figure(
  table(
    columns: (2fr, 3fr, 2.4fr, 1.5fr),
    align: (left, left, right, right),
    [*Месяц*], [*Группа*], [*Выручка, ₽*], [*Заказов*],
    [Октябрь], [Электроника], [495 523 810], [3339],
    [Октябрь], [Бытовая техника], [287 299 070], [3041],
    [Октябрь], [Аксессуары], [7 950 670], [2433],
    [Ноябрь], [Электроника], [464 981 510], [3169],
    [Ноябрь], [Бытовая техника], [268 120 800], [2907],
    [Ноябрь], [Аксессуары], [7 960 080], [2395],
  ),
  caption: [Выручка по группам товаров],
)

Скрипт звезды лежит в `sql/05_star_schema.sql`. Он создаёт измерения, заполняет их из нормализованной модели, переносит факты и строит индексы по ключам измерений.

= Запуск

```bash
createdb shop
psql -d shop -f sql/01_schema.sql
psql -d shop -f sql/02_seed.sql
psql -d shop -f sql/03_queries.sql
psql -d shop -f sql/04_indexes_explain.sql
psql -d shop -f sql/05_star_schema.sql
```

Скрипты выполняются по порядку на пустой базе. `02_seed.sql` занимает несколько секунд. Файл `04_indexes_explain.sql` создаёт индексы и витрину, поэтому повторный запуск на той же базе выдаст ошибку о существующих объектах.

= Источники

+ PostgreSQL 18 Documentation. The PostgreSQL Global Development Group.
  #link("https://www.postgresql.org/docs/18/")
+ Date C. J. SQL and Relational Theory: How to Write Accurate SQL Code. 3rd ed. O'Reilly, 2015.
+ Коннолли Т., Бегг К. Базы данных. Проектирование, реализация и сопровождение. 6-е изд. Вильямс, 2020.
+ Kimball R., Ross M. The Data Warehouse Toolkit. 3rd ed. Wiley, 2013.
