CREATE TABLE customers (
    customer_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email       varchar(120) NOT NULL UNIQUE,
    full_name   varchar(120) NOT NULL,
    phone       varchar(20),
    created_at  timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT customers_email_format CHECK (email LIKE '%_@_%.__%')
);

CREATE TABLE addresses (
    address_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id integer NOT NULL REFERENCES customers (customer_id) ON DELETE CASCADE,
    city        varchar(80) NOT NULL,
    street      varchar(120) NOT NULL,
    building    varchar(20) NOT NULL,
    apartment   varchar(20),
    postal_code char(6) NOT NULL,
    is_default  boolean NOT NULL DEFAULT false,
    CONSTRAINT addresses_postal_code CHECK (postal_code ~ '^[0-9]{6}$')
);

CREATE UNIQUE INDEX addresses_one_default
    ON addresses (customer_id)
    WHERE is_default;

CREATE TABLE categories (
    category_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name        varchar(60) NOT NULL UNIQUE,
    parent_id   integer REFERENCES categories (category_id) ON DELETE RESTRICT,
    CONSTRAINT categories_not_self CHECK (parent_id IS NULL OR parent_id <> category_id)
);

CREATE TABLE products (
    product_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_id integer NOT NULL REFERENCES categories (category_id) ON DELETE RESTRICT,
    sku         varchar(20) NOT NULL UNIQUE,
    name        varchar(160) NOT NULL,
    price       numeric(10, 2) NOT NULL,
    stock       integer NOT NULL DEFAULT 0,
    is_active   boolean NOT NULL DEFAULT true,
    CONSTRAINT products_price_positive CHECK (price > 0),
    CONSTRAINT products_stock_non_negative CHECK (stock >= 0)
);

CREATE TABLE orders (
    order_id    integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id integer NOT NULL REFERENCES customers (customer_id) ON DELETE RESTRICT,
    address_id  integer NOT NULL REFERENCES addresses (address_id) ON DELETE RESTRICT,
    status      varchar(20) NOT NULL DEFAULT 'new',
    created_at  timestamptz NOT NULL DEFAULT now(),
    shipped_at  timestamptz,
    CONSTRAINT orders_status_valid
        CHECK (status IN ('new', 'paid', 'shipped', 'delivered', 'cancelled')),
    CONSTRAINT orders_shipped_after_created
        CHECK (shipped_at IS NULL OR shipped_at >= created_at)
);

CREATE TABLE order_items (
    order_item_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id      integer NOT NULL REFERENCES orders (order_id) ON DELETE CASCADE,
    product_id    integer NOT NULL REFERENCES products (product_id) ON DELETE RESTRICT,
    quantity      integer NOT NULL,
    unit_price    numeric(10, 2) NOT NULL,
    CONSTRAINT order_items_quantity_positive CHECK (quantity > 0),
    CONSTRAINT order_items_price_positive CHECK (unit_price > 0),
    CONSTRAINT order_items_unique_product UNIQUE (order_id, product_id)
);

CREATE TABLE payments (
    payment_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id   integer NOT NULL REFERENCES orders (order_id) ON DELETE CASCADE,
    amount     numeric(10, 2) NOT NULL,
    method     varchar(20) NOT NULL,
    status     varchar(20) NOT NULL DEFAULT 'pending',
    paid_at    timestamptz,
    CONSTRAINT payments_amount_positive CHECK (amount > 0),
    CONSTRAINT payments_method_valid CHECK (method IN ('card', 'cash', 'transfer')),
    CONSTRAINT payments_status_valid CHECK (status IN ('pending', 'completed', 'failed', 'refunded')),
    CONSTRAINT payments_paid_at_required CHECK (status <> 'completed' OR paid_at IS NOT NULL)
);

CREATE TABLE reviews (
    review_id   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id  integer NOT NULL REFERENCES products (product_id) ON DELETE CASCADE,
    customer_id integer NOT NULL REFERENCES customers (customer_id) ON DELETE CASCADE,
    rating      smallint NOT NULL,
    comment     text,
    created_at  timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT reviews_rating_range CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT reviews_one_per_customer UNIQUE (product_id, customer_id)
);
