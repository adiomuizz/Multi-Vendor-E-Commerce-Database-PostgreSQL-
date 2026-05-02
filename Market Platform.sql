-- -----------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------
--- STEP 1 Build the Full Schema -----
--------------------------------------------------------------------------------------------------------
--- MUILTI-VENDOR E-COMMERCE PLATFORM DATABASE SCHEMA
--- 14 TABLES INCLUDING: PRODUCTION-GRADE CONSTRAINTS
------------------------------------------------------------------------------------------------------
------------------------------------------------------------------------------------------------------

--- TABLE: Users and Accounts
CREATE TABLE customers (
 customer_id        INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 full_name          VARCHAR(255) NOT NULL,
email               VARCHAR(255) NOT NULL UNIQUE,
phone_number        VARCHAR(20),
city                VARCHAR(100), 
state              VARCHAR(100),
loyalty_points      INT DEFAULT 0,
is_active          BOOLEAN DEFAULT TRUE,
Joined_at         TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE vendors (
 vendor_id          INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_name       VARCHAR(255) NOT NULL UNIQUE,
 owner_name         VARCHAR(255) NOT NULL,
contact_email       VARCHAR(255) NOT NULL UNIQUE,
contact_phone       VARCHAR(20),
bank_account        VARCHAR(50),
comission_rate      DECIMAL(5, 2) NOT NULL DEFAULT 8.00, --- 8% commission on sales
rating              DECIMAL(3, 2) DEFAULT 0.00,
total_sales          INTEGER      DEFAULT 0, 
is_verified          BOOLEAN      DEFAULT FALSE,
Joined_at         TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

--- TABLE: Product Catalog
CREATE TABLE categories (
 category_id        INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 category_name      VARCHAR(255) NOT NULL,
 parent_id       INT  REFERENCES categories(category_id) ON DELETE SET NULL,
slug             VARCHAR(255)  UNIQUE
);


CREATE TABLE products (
 product_id         INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 vendor_id          INT NOT NULL REFERENCES vendors(vendor_id) ON DELETE CASCADE,
 category_id        INT NOT NULL REFERENCES categories(category_id) ON DELETE CASCADE,
 product_name       VARCHAR(255) NOT NULL,
 description        TEXT,
 base_price          DECIMAL(12, 2) NOT NULL CHECK(base_price >= 0),
 is_active            BOOLEAN DEFAULT TRUE,
created_at         TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE product_variants (
 variant_id         INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 product_id         INT NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
 size               VARCHAR(50),
color              VARCHAR(50),
sku              VARCHAR(100) NOT NULL UNIQUE,
price             DECIMAL(12, 2) NOT NULL CHECK(price >= 0),
stock_quantity     INT NOT NULL DEFAULT 0 CHECK(stock_quantity >= 0),
weight_kg         DECIMAL(10, 2)
);

CREATE TABLE product_images (
 image_id           INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 product_id         INT NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
 image_url          TEXT NOT NULL,
 is_primary         BOOLEAN DEFAULT FALSE,
 display_order       INT DEFAULT 1 
);

--- TABLE: Orders and Transactions
CREATE TABLE orders (
 order_id           INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 customer_id        INT NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
 order_date        TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
status              VARCHAR(50) NOT NULL DEFAULT 'Pending' CHECK(status IN ('Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled', 'Refunded')),
 total_amount       DECIMAL(12, 2) NOT NULL DEFAULT 0,
 shipping_fee      DECIMAL(10, 2) NOT NULL DEFAULT 0,
 delivery_address   TEXT NOT NULL,
 delivery_city     VARCHAR(100), 
 notes              TEXT
);



CREATE TABLE order_items(
 order_item_id      INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 order_id           INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
 vendor_id          INT NOT NULL REFERENCES vendors(vendor_id) ON DELETE CASCADE,
 variant_id         INT NOT NULL REFERENCES product_variants(variant_id) ON DELETE CASCADE,
 quantity           INT NOT NULL CHECK(quantity > 0),
 unit_price         DECIMAL(12, 2) NOT NULL CHECK(unit_price >= 0),
 line_total         DECIMAL(12, 2) GENERATED ALWAYS AS (quantity * unit_price) STORED,
 commission_pct    DECIMAL(5, 2) NOT NULL,
 comission_amount  DECIMAL(12, 2) GENERATED ALWAYS AS (quantity * unit_price * commission_pct / 100) STORED,
 venodor_amount      DECIMAL(12, 2) GENERATED ALWAYS AS (quantity * unit_price *(1- commission_pct / 100)) STORED,
 item_status         VARCHAR(50) NOT NULL DEFAULT 'Pending' CHECK(item_status IN ('Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled', 'Refunded'))
);

--- TABLE : Payments and Payouts 
CREATE TABLE payments (
 payment_id         INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 order_id           INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
 payment_date       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 method             VARCHAR(50) NOT NULL CHECK(method IN ('Card', 'Transfer', 'Wallet', 'USSD', 'Cash')),
 amount             DECIMAL(12, 2) NOT NULL CHECK(amount >= 0),
 gateway_ref       VARCHAR(255) UNIQUE,
 status             VARCHAR(50) NOT NULL DEFAULT 'Success' CHECK(status IN ('Success', 'Failed','Pending', 'Refunded'))
);


CREATE TABLE vendor_payouts (
 payout_id          INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 vendor_id          INT NOT NULL REFERENCES vendors(vendor_id) ON DELETE CASCADE,
 period_start      DATE NOT NULL,
 period_end         DATE NOT NULL,
 gross_sales        DECIMAL(12, 2) NOT NULL CHECK(gross_sales >= 0),
 comission_deducted DECIMAL(12, 2) NOT NULL CHECK(comission_deducted >= 0),
 net_payout         DECIMAL(12, 2) NOT NULL CHECK(net_payout >= 0),
 status             VARCHAR(50) NOT NULL DEFAULT 'Pending' CHECK(status IN ('Pending', 'Processing', 'paid', 'Failed')),
 amount             DECIMAL(12, 2) NOT NULL CHECK(amount >= 0),
 paid_at           TIMESTAMP,
 bank_ref          VARCHAR(255)
);


--- TABLE : Reviews and Feedback
CREATE TABLE reviews (
 review_id          INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 item_id         INT NOT NULL REFERENCES order_items(order_item_id ) ON DELETE CASCADE,
 customer_id        INT NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
 rating             INT NOT NULL CHECK(rating BETWEEN 1 AND 5),
 review_text        VARCHAR (1000),
 comment             TEXT,
 is_verified         BOOLEAN DEFAULT TRUE,  --- purrhase = 'verified purchase',
 helpful_votes       INT DEFAULT 0,
 created_at          TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);



CREATE TABLE disputes (
 dispute_id          INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 item_id             INT NOT NULL REFERENCES order_items(order_item_id) ON DELETE CASCADE,
 raised_by           INT  NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
 reason              VARCHAR(255)  CHECK(reason IN ('not reecieved', 'Wrong Item', 'damaged', 'not as described', 'seller_fraud', 'other')),
 description         TEXT,
 status             VARCHAR(50) NOT NULL DEFAULT 'Open' CHECK(status IN ('Open', 'Investigating', 'Resolved Buyer', 'Resolved Seller', 'Closed')),
 resolution_notes   TEXT,
 raised_at           TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 resolved_at         TIMESTAMP 
);


---- Table: Promotions 
CREATE TABLE coupons (
 coupon_id           INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 code                VARCHAR(50) NOT NULL UNIQUE,
 discount_type       VARCHAR(20) NOT NULL CHECK(discount_type IN ('Percentage', 'Fixed Amount')),
 discount_value       DECIMAL(12, 2) NOT NULL CHECK(discount_value >= 0),
 min_order_value      DECIMAL(12, 2) DEFAULT 0,
 max_uses             INT,
 use_count            INT DEFAULT 0,
 valid_from         DATE NOT NULL, 
 valid_to           DATE NOT NULL,
vendor_id          INT REFERENCES vendors(vendor_id) ON DELETE CASCADE  --- Null means global coupon, otherwise it's vendor-specific
);

-- DROP TABLE IF EXISTS customers, vendors, categories, products, product_variants, product_images, orders, order_items, payments, vendor_payouts, reviews, disputes, coupons CASCADE;
--- INDEXS
CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_products_vendor ON products(vendor_id);
CREATE INDEX idx_orders_customer ON orders(customer_id);
CREATE INDEX idx_order_items_order ON order_items(order_id);
CREATE INDEX idx_order_items_variant ON order_items(variant_id);
CREATE INDEX idx_payments_order ON payments(order_id);
CREATE INDEX idx_reviews_items ON reviews(item_id);
CREATE INDEX idx_disputes_status ON disputes(status);
CREATE INDEX idx_coupons_code ON coupons(code);


-------------------------------- STEP 2  SEED DATA --------------------------------------
-----------------------------------------------------------------------------------------
----- CATEGORIES (HIERARCHY) -----
 
INSERT INTO categories (category_name, slug, parent_id) VALUES
('Electronics', 'electronics', NULL),
('Phone & Tablets', 'phone-tablets', 1),
('Laptops', 'laptops', 1),
('Accessories', 'accessories', 1),
('Fashion', 'fashion', NULL),
('Mens Clothing', 'mens-clothing', 5),
('Womens Clothing', 'womens-clothing', 5),
('Shoes', 'shoes', 5),
('Home & Kitchen', 'home-kitchen', NULL),
('Appliances', 'appliances', 9),
('Furniture', 'furniture', 9),
('Books', 'books', NULL)

---- VENDORS
INSERT INTO vendors (company_name, owner_name, contact_email, contact_phone,  comission_rate, rating, is_verified) VALUES
('Techgates NG', 'Emeka Eze', 'emeka@tecgadgets.ng', '08011110001', 8.0, 4.7, TRUE),
('FashionHub Lagos', 'Amara Obi', 'amara@fashionhub.ng', '08022220002', 10.0, 4.5, TRUE),
('Bookworld Nigeria', 'Chidi Nwosu', 'chidi@bookworld.ng', '08033330003', 6.0, 4.8, TRUE),
('HomeDecor Pro', 'Ngozi Okafor', 'ngozi@homedecor.ng', '08044440004', 9.0, 4.2, TRUE),
('GadgetKing', 'Bola Adewale', 'bola@gadgetking.ng', '08055550005', 8.5, 4.6, TRUE),
('StyleQueen', 'Temi Adeyemi', 'temi@stylequeen.ng', '080666660006', 10.0, 4.3, FALSE);

--- CUSTOMERS
INSERT INTO customers (full_name, email, phone_number, city, state, loyalty_points) VALUES
('Kola Martimns', 'Kola@email.com', '09011110001', 'Lagos', 'Lagos', 250),
('Ngozi Eze', 'ngozi@email.com', '09022220002', 'Abuja', 'FCT', 180),
('Chidi Nwosu', 'chidi@email.com', '09033330003', 'Enugu', 'Enugu', 420),
('Amara Obi', 'amara@email.com', '09044440004', 'Ibadan', 'Oyo', 90),
('Bola Adewale', 'bola@email.com', '09055550005', 'Lagos', 'Lagos', 600),
('Temi Adeyemi', 'temi@email.com', '09066660006', 'Kano', 'Kano', 30),
('Chioma Nwachukwu', 'chioma@email.com', '09077770007', 'Owerri', 'Imo', 310);

--- PRODUCTS AND VARIANTS
INSERT INTO products (vendor_id, category_id, product_name, base_price) VALUES
(1, 2, 'iPhone 15 Pro',     900000),
(1, 2, 'Samsung Galaxy 24', 750000), 
(1,3, 'HP Spectre x360', 8500000),
(5, 2, 'Tecno Phantom X2e', 3500000),
(5,4, 'USB-C Fast Charger 65w', 8500),
(2, 6, 'Mens Agbada Set', 35000),
(2,7, 'Ankara Maxi Dress', 18500),
(6, 8, 'Designer Leather Sneakers', 45000),
(3, 12, 'Clean Code by Robert C. Martin', 6500),
(3, 12, 'SQL Performance Explained', 5800),
(4, 11, 'Ergonomic Office Chair', 85000),
(4, 10, 'Blueray Air Fryer', 95000);

INSERT INTO product_variants (product_id, size, color, sku, price, stock_quantity, weight_kg) VALUES
(1,  '256GB','Space Black', 'IP15P-256-BLK', 900000, 8,  0.19),
(1,  '256GB','Natural Ti',  'IP15P-256-TIT', 920000, 5,  0.19),
(2,  '256GB','Phantom Black','SGS24-256-BLK', 750000, 12, 0.17),
(3,  '16GB', 'Silver',      'HP-SPX-16-SIL', 850000, 4,  1.34),
(4,  '256GB','Midnight Blk','TCN-PX2-BLK',   350000, 20, 0.21),
(5,  NULL,   'White',       'USB65W-WHT',     8500,  80,  0.09),
(6,  'XL',   'Gold/Navy',   'AGBADA-XL-GN',  35000, 15,  0.6),
(7,  'M',    'Purple',      'ANKARA-M-PUR',   18500, 25,  0.3),
(8,  '43',   'White',       'LSNKR-43-WHT',  45000, 10,  0.9),
(9,  NULL,   NULL,          'BOOK-CC-001',    6500, 100,  0.4),
(10, NULL,   NULL,          'BOOK-SQL-001',   5800,  80,  0.35),
(11, NULL,   'Black',       'CHAIR-ERG-BLK', 85000,  6,  12.0),
(12, NULL,   'Silver',      'GAS-4BNR-SLV',  95000,  3,  8.5);


-- ORDERS (realistic Nigerian e-commerce pattern)
INSERT INTO orders (customer_id,status,total_amount,shipping_fee,delivery_address,delivery_city) VALUES
(1,'Delivered', 908500, 2500,'15 Admiralty Way, Lekki Phase 1','Lagos'),
(2,'Delivered', 756500, 3000,'Plot 22 Wuse 2, Abuja',          'Abuja'),
(3,'Shipped',   855800, 2500,'5 Oguta Road, Onitsha',           'Anambra'),
(4,'Delivered',  53500, 1500,'12 Ring Road, Ibadan',            'Ibadan'),
(5,'Delivered',  12300, 1000,'4 Allen Ave, Ikeja',              'Lagos'),
(1,'Processing', 91000, 2000,'15 Admiralty Way, Lekki Phase 1','Lagos'),
(6,'Pending',   355000, 4000,'17 Kano City Road, Kano',         'Kano'),
(7,'Delivered',  95000, 2500,'9 Aba Road, Owerri',              'Imo'),
(5,'Cancelled',  18500, 1500,'4 Allen Ave, Ikeja',              'Lagos'),
(3,'Delivered',  90800, 2500,'5 Oguta Road, Onitsha',           'Anambra');
      

INSERT INTO order_items (order_id,vendor_id,variant_id,quantity,unit_price,commission_pct,item_status) VALUES
(1,  1, 1, 1, 900000, 8.0, 'Delivered'),
(1,  5, 6, 1,   8500, 8.5, 'Delivered'),
(2,  1, 3, 1, 750000, 8.0, 'Delivered'),
(2,  3,10, 1,   5800, 6.0, 'Delivered'),
(3,  1, 4, 1, 850000, 8.0, 'Shipped'),
(3,  3, 9, 1,   6500, 6.0, 'Shipped'),  -- wrong item dispute later
(4,  2, 7, 1,  18500,10.0, 'Delivered'),
(4,  2, 8, 1,  45000,10.0, 'Delivered'),-- 2 vendors in one order
(5,  3, 9, 1,   6500, 6.0, 'Delivered'),
(5,  3,10, 1,   5800, 6.0, 'Delivered'),
(6,  4,11, 1,  85000, 9.0, 'Processing'),
(7,  1, 5, 1, 350000, 8.5, 'Pending'),  -- GadgetKing listed Tecno
(8,  4,12, 1,  95000, 9.0, 'Delivered'),
(9,  2, 8, 1,  18500,10.0, 'Refunded'),
(10, 1, 1, 1, 900000, 8.0, 'Delivered'),
(10, 5, 6, 1,   8500, 8.5, 'Delivered');



INSERT INTO payments VALUES
(DEFAULT, 1,  NOW() - INTERVAL '20 days', 'Card',     908500, 'PAY-K001-20260110', 'Success'),
(DEFAULT, 2,  NOW() - INTERVAL '18 days', 'Transfer', 756500, 'PAY-K002-20260112', 'Success'),
(DEFAULT, 4,  NOW() - INTERVAL '10 days', 'Wallet',    53500, 'PAY-K004-20260120', 'Success'),
(DEFAULT, 5,  NOW() - INTERVAL '8 days',  'Card',      12300, 'PAY-K005-20260122', 'Success'),
(DEFAULT, 8,  NOW() - INTERVAL '5 days',  'Transfer',  95000, 'PAY-K008-20260125', 'Success'),
(DEFAULT, 10, NOW() - INTERVAL '3 days',  'Card',      90800, 'PAY-K010-20260127', 'Success');
-- Orders 3,6,7,9 not yet paidpayment_id       


INSERT INTO reviews (item_id,customer_id,rating,review_text,comment) VALUES
(1,  1, 5, 'Excellent phone!',  'Delivered fast, original product, very happy.'),
(2,  1, 4, 'Good charger',      'Works great, charges super fast. Recommended.'),
(3,  2, 5, 'Best Samsung ever', 'Screen quality is incredible. Delivery was prompt.'),
(4,  2, 5, 'Great SQL book',    'Clear explanations, exactly what I needed.'),
(7,  4, 3, 'Nice dress',        'Good quality but colour slightly different from photos.'),
(8,  4, 4, 'Good sneakers',     'True to size, comfortable and stylish.'),
(9,  5, 5, 'Must-read book',    'Changed how I think about writing code.'),
(10, 5, 5, 'Best SQL resource', 'Every developer should have this.'),
(13, 7, 4, 'Good cooker',       'Solid build, but delivery took 5 days.'),
(15, 5, 5, 'Amazing iPhone',    'Battery life is exceptional. Came sealed.'); 

INSERT INTO disputes (item_id,raised_by,reason,description,status,resolution_notes,resolved_at) VALUES
(6, 3,'Wrong Item','I ordered SQL Performance Explained but received a different book.',
 'Resolved Buyer','Seller confirmed wrong item shipped. Full refund issued to customer.',NOW()-INTERVAL'2 days');


INSERT INTO coupons (code,discount_type,discount_value,min_order_value,max_uses,valid_from,valid_to) VALUES
('WELCOME10',  'Percentage',  10, 5000,  NULL, '2026-01-01','2026-12-31'),
('LAGOS500',   'Fixed Amount',   500, 20000,  500, '2026-01-01','2026-06-30'),
('FLASH20',    'Percentage',  20, 50000,   50, '2026-03-01','2026-03-31');

/*
TRUNCATE TABLE customers RESTART IDENTITY CASCADE;
TRUNCATE TABLE vendors RESTART IDENTITY CASCADE;
TRUNCATE TABLE order_items RESTART IDENTITY CASCADE;
TRUNCATE TABLE orders RESTART IDENTITY CASCADE;
TRUNCATE TABLE payments RESTART IDENTITY CASCADE;
TRUNCATE TABLE product_variants RESTART IDENTITY CASCADE;
TRUNCATE TABLE products RESTART IDENTITY CASCADE;
TRUNCATE TABLE categories RESTART IDENTITY CASCADE;
TRUNCATE TABLE reviews RESTART IDENTITY CASCADE;
TRUNCATE TABLE disputes RESTART IDENTITY CASCADE;
*/

 -- ============================================================
-- PROC 1: Place an order — validates stock, inserts all items,
--         calculates totals, deducts stock atomically
-- ============================================================
CREATE OR REPLACE PROCEDURE place_order(
    p_customer_id   INT,
    p_address       TEXT,
    p_city          VARCHAR(80),
    p_coupon_code   VARCHAR(30) DEFAULT NULL,
    VARIADIC p_items INT[] DEFAULT '{}'      -- ✅ explicit default added
)
LANGUAGE plpgsql AS $$
DECLARE
    v_order_id      INT;
    v_total         DECIMAL := 0;
    v_discount      DECIMAL := 0;
    v_coupon        RECORD;
    v_variant       RECORD;
    v_vendor_id     INT;
    v_commission    DECIMAL;
    i               INT;
BEGIN
    -- Validate coupon if provided
    IF p_coupon_code IS NOT NULL THEN
        SELECT * INTO v_coupon FROM coupons
        WHERE code = p_coupon_code
          AND valid_from <= CURRENT_DATE
          AND valid_to >= CURRENT_DATE
          AND (max_uses IS NULL OR used_count < max_uses);

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Invalid or expired coupon: %', p_coupon_code;
        END IF;
    END IF;

    -- Create the order shell
    INSERT INTO orders (customer_id, status, delivery_address, delivery_city)
    VALUES (p_customer_id, 'Pending', p_address, p_city)
    RETURNING order_id INTO v_order_id;

    -- Process each item (pairs: variant_id, qty)
    i := 1;
    WHILE i < array_length(p_items, 1) LOOP
        DECLARE
            v_variant_id INT := p_items[i];
            v_qty        INT := p_items[i+1];
        BEGIN
            SELECT pv.*, p.vendor_id, v.commission_rate
            INTO v_variant
            FROM product_variants pv
            JOIN products p  ON pv.product_id = p.product_id
            JOIN vendors  v  ON p.vendor_id   = v.vendor_id
            WHERE pv.variant_id = v_variant_id;

            IF NOT FOUND THEN
                RAISE EXCEPTION 'Variant % not found', v_variant_id;
            END IF;

            IF v_variant.stock_qty < v_qty THEN
                RAISE EXCEPTION 'Insufficient stock for SKU: %. Available: %, requested: %',
                    v_variant.sku, v_variant.stock_qty, v_qty;
            END IF;

            INSERT INTO order_items
                (order_id, vendor_id, variant_id, quantity, unit_price, commission_pct)
            VALUES
                (v_order_id, v_variant.vendor_id, v_variant_id,
                 v_qty, v_variant.price, v_variant.commission_rate);

            -- Deduct stock
            UPDATE product_variants
            SET stock_qty = stock_qty - v_qty
            WHERE variant_id = v_variant_id;

            v_total := v_total + (v_variant.price * v_qty);
        END;
        i := i + 2;
    END LOOP;

    -- Apply coupon discount
    IF v_coupon IS NOT NULL THEN
        IF v_total < v_coupon.min_order_value THEN
            RAISE EXCEPTION 'Order total ₦% is below coupon minimum ₦%', v_total, v_coupon.min_order_value;
        END IF;
        IF v_coupon.discount_type = 'percent' THEN
            v_discount := v_total * v_coupon.discount_value / 100;
        ELSE
            v_discount := v_coupon.discount_value;
        END IF;
        UPDATE coupons SET used_count = used_count + 1 WHERE code = p_coupon_code;
    END IF;

    -- Update order total
    UPDATE orders SET total_amount = v_total - v_discount WHERE order_id = v_order_id;

    RAISE NOTICE 'Order % created. Subtotal: ₦%, Discount: ₦%, Total: ₦%',
        v_order_id, v_total, v_discount, v_total - v_discount;
END;
$$;

 -- ROLLBACK;
-- Usage
-- CALL place_order(1, '15 Admiralty Way, Lekki', 'Lagos', 'WELCOME10', 1, 1, 6, 2);


-- ============================================================
-- PROC 2: Process vendor payout for a period
-- ============================================================
CREATE OR REPLACE PROCEDURE process_vendor_payout(
    p_vendor_id     INT,
    p_period_start  DATE,
    p_period_end    DATE
)
LANGUAGE plpgsql AS $$
DECLARE
    v_gross     DECIMAL;
    v_commission DECIMAL;
    v_net       DECIMAL;
    v_existing  INT;
BEGIN
    -- Check no duplicate payout for same period
    SELECT COUNT(*) INTO v_existing FROM vendor_payouts
    WHERE vendor_id = p_vendor_id
      AND period_start = p_period_start
      AND status NOT IN ('failed');

    IF v_existing > 0 THEN
        RAISE EXCEPTION 'Payout already exists for vendor % in this period', p_vendor_id;
    END IF;

    -- Calculate earnings from delivered items in the period
    SELECT
        COALESCE(SUM(oi.line_total), 0),
        COALESCE(SUM(oi.commission_amt), 0),
        COALESCE(SUM(oi.vendor_earning), 0)
    INTO v_gross, v_commission, v_net
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    WHERE oi.vendor_id   = p_vendor_id
      AND oi.item_status = 'delivered'
      AND o.order_date BETWEEN p_period_start AND p_period_end;

    IF v_net = 0 THEN
        RAISE NOTICE 'No delivered earnings for vendor % in this period', p_vendor_id;
        RETURN;
    END IF;

    INSERT INTO vendor_payouts
        (vendor_id, period_start, period_end, gross_sales, commission_deducted, net_payout, status)
    VALUES
        (p_vendor_id, p_period_start, p_period_end, v_gross, v_commission, v_net, 'pending');

    RAISE NOTICE 'Payout queued for vendor %: Gross=₦%, Commission=₦%, Net=₦%',
        p_vendor_id, v_gross, v_commission, v_net;
END;
$$;

-- ============================================================
-- TRIGGER 1: Auto-update vendor rating when a review is added
-- ============================================================
CREATE OR REPLACE FUNCTION update_vendor_rating()
RETURNS TRIGGER AS $$
DECLARE
    v_vendor_id INT;
    v_new_rating DECIMAL;
BEGIN
    SELECT oi.vendor_id INTO v_vendor_id
    FROM order_items oi WHERE oi.item_id = NEW.item_id;

    SELECT ROUND(AVG(r.rating), 2) INTO v_new_rating
    FROM reviews r
    JOIN order_items oi ON r.item_id = oi.item_id
    WHERE oi.vendor_id = v_vendor_id;

    UPDATE vendors SET rating = v_new_rating WHERE vendor_id = v_vendor_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_update_vendor_rating
AFTER INSERT OR UPDATE ON reviews
FOR EACH ROW EXECUTE FUNCTION update_vendor_rating();


-- ============================================================
-- TRIGGER 2: Prevent reviewing without a verified purchase
-- ============================================================
CREATE OR REPLACE FUNCTION check_review_eligibility()
RETURNS TRIGGER AS $$
DECLARE
    v_status VARCHAR;
BEGIN
    SELECT item_status INTO v_status
    FROM order_items
    WHERE item_id = NEW.item_id
      AND order_id IN (
          SELECT order_id FROM orders WHERE customer_id = NEW.customer_id
      );

    IF NOT FOUND OR v_status NOT IN ('delivered') THEN
        RAISE EXCEPTION 'You can only review items that have been delivered to you.';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_review_eligibility
BEFORE INSERT ON reviews
FOR EACH ROW EXECUTE FUNCTION check_review_eligibility();


-- ============================================================
-- TRIGGER 3: Auto-flag orders with disputed items
-- ============================================================
CREATE OR REPLACE FUNCTION flag_disputed_order()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE orders SET status = 'processing'  -- holds the order
    WHERE order_id = (
        SELECT order_id FROM order_items WHERE item_id = NEW.item_id
    )
    AND status = 'delivered';

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_flag_dispute
AFTER INSERT ON disputes
FOR EACH ROW EXECUTE FUNCTION flag_disputed_order();


-- ============================================================
-- TRIGGER 4: Loyalty points — award on delivery
-- ============================================================
CREATE OR REPLACE FUNCTION award_loyalty_points()
RETURNS TRIGGER AS $$
DECLARE
    v_customer_id INT;
    v_points INT;
BEGIN
    IF NEW.item_status = 'delivered' AND OLD.item_status != 'delivered' THEN
        SELECT o.customer_id INTO v_customer_id
        FROM orders o WHERE o.order_id = NEW.order_id;

        v_points := FLOOR(NEW.line_total / 1000);  -- 1 point per ₦1,000 spent

        UPDATE customers
        SET loyalty_points = loyalty_points + v_points
        WHERE customer_id = v_customer_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_loyalty_points
AFTER UPDATE ON order_items
FOR EACH ROW EXECUTE FUNCTION award_loyalty_points();


--- Business Analytics Queries
-- ============================================================
-- Q1: Vendor scoreboard — GMV, earnings, rating, disputes
-- ============================================================
WITH vendor_metrics AS (
    SELECT
        v.vendor_id,
        v.company_name AS shop_name,
        v.rating,
        v.comission_rate,
        COUNT(DISTINCT oi.order_id)                     AS orders,
        SUM(oi.line_total)                              AS gmv,
        SUM(oi.venodor_amount )                          AS net_earnings,
        SUM(oi. comission_amount)                          AS platform_earned,
        COUNT(CASE WHEN oi.item_status='delivered' THEN 1 END) AS delivered,
        COUNT(CASE WHEN oi.item_status='returned'  THEN 1 END) AS returns
    FROM vendors v
    LEFT JOIN order_items oi ON v.vendor_id = oi.vendor_id
    GROUP BY v.vendor_id, v.company_name, v.rating, v.comission_rate
),
dispute_counts AS (
    SELECT oi.vendor_id, COUNT(*) AS disputes
    FROM disputes d
    JOIN order_items oi ON d.item_id = oi.order_item_id 
    GROUP BY oi.vendor_id
)
SELECT
    vm.shop_name,
    vm.rating,
    vm.orders,
    COALESCE(vm.gmv,0) AS gmv,
    COALESCE(vm.net_earnings,0) AS net_earnings,
    COALESCE (vm.platform_earned,0) AS platform_earned,
    COALESCE(dc.disputes, 0)                            AS disputes,
    COALESCE(ROUND(vm.returns * 100.0 / NULLIF(vm.delivered+vm.returns,0),1),0) AS return_rate_pct,
    RANK() OVER (ORDER BY vm.gmv DESC)                 AS gmv_rank
FROM vendor_metrics vm
LEFT JOIN dispute_counts dc ON vm.vendor_id = dc.vendor_id
ORDER BY gmv_rank;


-- ============================================================
-- Q2: Customer RFM analysis (Recency, Frequency, Monetary)
--     Used for marketing segmentation
-- ============================================================
WITH rfm_base AS (
    SELECT
        c.customer_id,
        c.full_name,
        c.city,
        MAX(o.order_date)                               AS last_order_date,
        COUNT(DISTINCT o.order_id)                      AS frequency,
        SUM(o.total_amount)                             AS monetary
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.status NOT IN ('Cancelled')
    GROUP BY c.customer_id, c.full_name, c.city
),
rfm_scored AS (
    SELECT *,
        EXTRACT(DAY FROM NOW() - last_order_date)       AS recency_days,
        NTILE(5) OVER (ORDER BY last_order_date DESC)   AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC)          AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC)           AS m_score
    FROM rfm_base
)
SELECT
    full_name, city,
    recency_days, frequency, monetary,
    r_score, f_score, m_score,
    r_score + f_score + m_score                        AS rfm_total,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 3                  THEN 'Loyal customers'
        WHEN r_score >= 4 AND f_score <= 2                  THEN 'Recent buyers'
        WHEN r_score <= 2 AND m_score >= 4                  THEN 'At-risk VIPs'
        WHEN r_score <= 2 AND f_score <= 2                  THEN 'Lost customers'
        ELSE                                                     'Potential loyalists'
    END AS segment
FROM rfm_scored
ORDER BY rfm_total DESC;


-- ============================================================
-- Q3: Category performance — GMV, avg order value, top vendor
-- ============================================================
WITH cat_stats AS (
    SELECT
        c.category_name,
        COUNT(DISTINCT oi.order_id)                     AS orders,
        SUM(oi.line_total)                              AS gmv,
        ROUND(AVG(oi.line_total), 0)                    AS avg_line_value,
        COUNT(DISTINCT p.vendor_id)                     AS active_vendors
    FROM order_items oi
    JOIN product_variants pv ON oi.variant_id = pv.variant_id
    JOIN products p          ON pv.product_id  = p.product_id
    JOIN categories c        ON p.category_id  = c.category_id
    GROUP BY c.category_id, c.category_name
),
top_vendor_per_cat AS (
    SELECT DISTINCT ON (c.category_id)
        c.category_name,
        v.company_name                                AS top_vendor
    FROM order_items oi
    JOIN product_variants pv ON oi.variant_id = pv.variant_id
    JOIN products p          ON pv.product_id  = p.product_id
    JOIN categories c        ON p.category_id  = c.category_id
    JOIN vendors v           ON p.vendor_id    = v.vendor_id
    GROUP BY c.category_id, c.category_name, v.vendor_id, v.company_name
    ORDER BY c.category_id, SUM(oi.line_total) DESC
)
SELECT cs.*, tv.top_vendor,
    RANK() OVER (ORDER BY cs.gmv DESC)                 AS gmv_rank
FROM cat_stats cs
LEFT JOIN top_vendor_per_cat tv ON cs.category_name = tv.category_name
ORDER BY gmv_rank;


-- ============================================================
-- Q4: Low stock alert with days-of-inventory estimate
-- ============================================================
WITH daily_velocity AS (
    SELECT
        oi.variant_id,
        COUNT(*) / GREATEST(EXTRACT(DAY FROM NOW() - MIN(o.order_date)), 1) AS units_per_day
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.status NOT IN ('Cancelled')
    GROUP BY oi.variant_id
)
SELECT
    p.product_name,
    pv.sku,
    pv.color,
    pv.size,
    pv.stock_quantity                                         AS current_stock,
    v.company_name                                         AS vendor,
    ROUND(dv.units_per_day, 2)                         AS daily_sales_rate,
    ROUND(pv.stock_quantity / NULLIF(dv.units_per_day, 0), 0) AS days_of_inventory,
    CASE
        WHEN pv.stock_quantity = 0                         THEN 'OUT OF STOCK'
        WHEN pv.stock_quantity / NULLIF(dv.units_per_day,0) <= 7 THEN 'Critical — restock now'
        WHEN pv.stock_quantity / NULLIF(dv.units_per_day,0) <= 30 THEN 'Low — restock soon'
        ELSE                                               'OK'
    END AS stock_status
FROM product_variants pv
JOIN products p ON pv.product_id = p.product_id
JOIN vendors  v ON p.vendor_id   = v.vendor_id
LEFT JOIN daily_velocity dv ON pv.variant_id = dv.variant_id
ORDER BY days_of_inventory NULLS FIRST;


-- ============================================================
-- Q5: Dispute resolution report — SLA tracking
-- ============================================================
SELECT
    d.dispute_id,
    c.full_name                                         AS customer,
    v.company_name                                         AS vendor,
    d.reason,
    d.status,
    d.raised_at,
    d.resolved_at,
    EXTRACT(DAY FROM COALESCE(d.resolved_at, NOW()) - d.raised_at) AS age_days,
    CASE
        WHEN d.status IN ('Resolved buyer','Resolved seller','closed') THEN 'Resolved'
        WHEN EXTRACT(DAY FROM NOW() - d.raised_at) > 7 THEN 'Overdue — SLA breached'
        WHEN EXTRACT(DAY FROM NOW() - d.raised_at) > 3 THEN 'Approaching SLA'
        ELSE                                                  'Within SLA'
    END AS sla_status
FROM disputes d
JOIN order_items oi ON d.item_id   = oi.order_item_id
JOIN customers   c  ON d.raised_by = c.customer_id
JOIN vendors     v  ON oi.vendor_id = v.vendor_id
ORDER BY d.raised_at DESC;






















