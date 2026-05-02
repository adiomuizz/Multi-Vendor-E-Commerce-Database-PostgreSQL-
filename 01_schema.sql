-- ============================================================
-- FILE: sql/schema/01_schema.sql
-- MULTIVENDOR E-COMMERCE PLATFORM — TABLE DEFINITIONS
-- PostgreSQL 15+
-- ============================================================

-- TABLE: Users and Accounts
CREATE TABLE customers (
    customer_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name     VARCHAR(255) NOT NULL,
    email         VARCHAR(255) NOT NULL UNIQUE,
    phone_number  VARCHAR(20),
    city          VARCHAR(100),
    state         VARCHAR(100),
    loyalty_points INT DEFAULT 0,
    is_active     BOOLEAN DEFAULT TRUE,
    joined_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE vendors (
    vendor_id      INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    company_name   VARCHAR(255) NOT NULL UNIQUE,
    owner_name     VARCHAR(255) NOT NULL,
    contact_email  VARCHAR(255) NOT NULL UNIQUE,
    contact_phone  VARCHAR(20),
    bank_account   VARCHAR(50),
    comission_rate DECIMAL(5, 2) NOT NULL DEFAULT 8.00,
    rating         DECIMAL(3, 2) DEFAULT 0.00,
    total_sales    INTEGER DEFAULT 0,
    is_verified    BOOLEAN DEFAULT FALSE,
    joined_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- TABLE: Product Catalog
CREATE TABLE categories (
    category_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_name VARCHAR(255) NOT NULL,
    parent_id     INT REFERENCES categories(category_id) ON DELETE SET NULL,
    slug          VARCHAR(255) UNIQUE
);

CREATE TABLE products (
    product_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vendor_id    INT NOT NULL REFERENCES vendors(vendor_id) ON DELETE CASCADE,
    category_id  INT NOT NULL REFERENCES categories(category_id) ON DELETE CASCADE,
    product_name VARCHAR(255) NOT NULL,
    description  TEXT,
    base_price   DECIMAL(12, 2) NOT NULL CHECK(base_price >= 0),
    is_active    BOOLEAN DEFAULT TRUE,
    created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE product_variants (
    variant_id     INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id     INT NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    size           VARCHAR(50),
    color          VARCHAR(50),
    sku            VARCHAR(100) NOT NULL UNIQUE,
    price          DECIMAL(12, 2) NOT NULL CHECK(price >= 0),
    stock_quantity INT NOT NULL DEFAULT 0 CHECK(stock_quantity >= 0),
    weight_kg      DECIMAL(10, 2)
);

CREATE TABLE product_images (
    image_id      INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id    INT NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    image_url     TEXT NOT NULL,
    is_primary    BOOLEAN DEFAULT FALSE,
    display_order INT DEFAULT 1
);

-- TABLE: Orders and Transactions
CREATE TABLE orders (
    order_id         INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id      INT NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
    order_date       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status           VARCHAR(50) NOT NULL DEFAULT 'Pending'
                     CHECK(status IN ('Pending','Processing','Shipped','Delivered','Cancelled','Refunded')),
    total_amount     DECIMAL(12, 2) NOT NULL DEFAULT 0,
    shipping_fee     DECIMAL(10, 2) NOT NULL DEFAULT 0,
    delivery_address TEXT NOT NULL,
    delivery_city    VARCHAR(100),
    notes            TEXT
);

CREATE TABLE order_items (
    order_item_id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id         INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    vendor_id        INT NOT NULL REFERENCES vendors(vendor_id) ON DELETE CASCADE,
    variant_id       INT NOT NULL REFERENCES product_variants(variant_id) ON DELETE CASCADE,
    quantity         INT NOT NULL CHECK(quantity > 0),
    unit_price       DECIMAL(12, 2) NOT NULL CHECK(unit_price >= 0),
    line_total       DECIMAL(12, 2) GENERATED ALWAYS AS (quantity * unit_price) STORED,
    commission_pct   DECIMAL(5, 2) NOT NULL,
    comission_amount DECIMAL(12, 2) GENERATED ALWAYS AS (quantity * unit_price * commission_pct / 100) STORED,
    venodor_amount   DECIMAL(12, 2) GENERATED ALWAYS AS (quantity * unit_price * (1 - commission_pct / 100)) STORED,
    item_status      VARCHAR(50) NOT NULL DEFAULT 'Pending'
                     CHECK(item_status IN ('Pending','Processing','Shipped','Delivered','Cancelled','Refunded'))
);

-- TABLE: Payments and Payouts
CREATE TABLE payments (
    payment_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id     INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    method       VARCHAR(50) NOT NULL CHECK(method IN ('Card','Transfer','Wallet','USSD','Cash')),
    amount       DECIMAL(12, 2) NOT NULL CHECK(amount >= 0),
    gateway_ref  VARCHAR(255) UNIQUE,
    status       VARCHAR(50) NOT NULL DEFAULT 'Success'
                 CHECK(status IN ('Success','Failed','Pending','Refunded'))
);

CREATE TABLE vendor_payouts (
    payout_id           INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vendor_id           INT NOT NULL REFERENCES vendors(vendor_id) ON DELETE CASCADE,
    period_start        DATE NOT NULL,
    period_end          DATE NOT NULL,
    gross_sales         DECIMAL(12, 2) NOT NULL CHECK(gross_sales >= 0),
    comission_deducted  DECIMAL(12, 2) NOT NULL CHECK(comission_deducted >= 0),
    net_payout          DECIMAL(12, 2) NOT NULL CHECK(net_payout >= 0),
    status              VARCHAR(50) NOT NULL DEFAULT 'Pending'
                        CHECK(status IN ('Pending','Processing','paid','Failed')),
    amount              DECIMAL(12, 2) NOT NULL CHECK(amount >= 0),
    paid_at             TIMESTAMP,
    bank_ref            VARCHAR(255)
);

-- TABLE: Reviews and Feedback
CREATE TABLE reviews (
    review_id     INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    item_id       INT NOT NULL REFERENCES order_items(order_item_id) ON DELETE CASCADE,
    customer_id   INT NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
    rating        INT NOT NULL CHECK(rating BETWEEN 1 AND 5),
    review_text   VARCHAR(1000),
    comment       TEXT,
    is_verified   BOOLEAN DEFAULT TRUE,
    helpful_votes INT DEFAULT 0,
    created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE disputes (
    dispute_id       INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    item_id          INT NOT NULL REFERENCES order_items(order_item_id) ON DELETE CASCADE,
    raised_by        INT NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
    reason           VARCHAR(255) CHECK(reason IN ('not received','Wrong Item','damaged','not as described','seller_fraud','other')),
    description      TEXT,
    status           VARCHAR(50) NOT NULL DEFAULT 'Open'
                     CHECK(status IN ('Open','Investigating','Resolved Buyer','Resolved Seller','Closed')),
    resolution_notes TEXT,
    raised_at        TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    resolved_at      TIMESTAMP
);

-- TABLE: Promotions
CREATE TABLE coupons (
    coupon_id       INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code            VARCHAR(50) NOT NULL UNIQUE,
    discount_type   VARCHAR(20) NOT NULL CHECK(discount_type IN ('Percentage','Fixed Amount')),
    discount_value  DECIMAL(12, 2) NOT NULL CHECK(discount_value >= 0),
    min_order_value DECIMAL(12, 2) DEFAULT 0,
    max_uses        INT,
    use_count       INT DEFAULT 0,
    valid_from      DATE NOT NULL,
    valid_to        DATE NOT NULL,
    vendor_id       INT REFERENCES vendors(vendor_id) ON DELETE CASCADE
);

-- INDEXES
CREATE INDEX idx_products_category  ON products(category_id);
CREATE INDEX idx_products_vendor    ON products(vendor_id);
CREATE INDEX idx_orders_customer    ON orders(customer_id);
CREATE INDEX idx_order_items_order  ON order_items(order_id);
CREATE INDEX idx_order_items_variant ON order_items(variant_id);
CREATE INDEX idx_payments_order     ON payments(order_id);
CREATE INDEX idx_reviews_items      ON reviews(item_id);
CREATE INDEX idx_disputes_status    ON disputes(status);
CREATE INDEX idx_coupons_code       ON coupons(code);
