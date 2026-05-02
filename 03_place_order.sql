-- ============================================================
-- FILE: sql/procedures/03_place_order.sql
-- Atomically validates stock, inserts items, applies coupon,
-- deducts inventory, and finalises order total.
-- ============================================================
CREATE OR REPLACE PROCEDURE place_order(
    p_customer_id  INT,
    p_address      TEXT,
    p_city         VARCHAR(80),
    p_coupon_code  VARCHAR(30) DEFAULT NULL,
    VARIADIC p_items INT[] DEFAULT '{}'
)
LANGUAGE plpgsql AS $$
DECLARE
    v_order_id   INT;
    v_total      DECIMAL := 0;
    v_discount   DECIMAL := 0;
    v_coupon     RECORD;
    v_variant    RECORD;
    i            INT;
BEGIN
    -- Validate coupon if provided
    IF p_coupon_code IS NOT NULL THEN
        SELECT * INTO v_coupon FROM coupons
        WHERE code = p_coupon_code
          AND valid_from <= CURRENT_DATE
          AND valid_to   >= CURRENT_DATE
          AND (max_uses IS NULL OR use_count < max_uses);

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Invalid or expired coupon: %', p_coupon_code;
        END IF;
    END IF;

    -- Create the order shell
    INSERT INTO orders (customer_id, status, delivery_address, delivery_city)
    VALUES (p_customer_id, 'Pending', p_address, p_city)
    RETURNING order_id INTO v_order_id;

    -- Process each item pair (variant_id, quantity)
    i := 1;
    WHILE i < array_length(p_items, 1) LOOP
        DECLARE
            v_variant_id INT := p_items[i];
            v_qty        INT := p_items[i + 1];
        BEGIN
            SELECT pv.*, p.vendor_id, v.comission_rate AS commission_rate
            INTO v_variant
            FROM product_variants pv
            JOIN products p ON pv.product_id = p.product_id
            JOIN vendors  v ON p.vendor_id   = v.vendor_id
            WHERE pv.variant_id = v_variant_id;

            IF NOT FOUND THEN
                RAISE EXCEPTION 'Variant % not found', v_variant_id;
            END IF;

            IF v_variant.stock_quantity < v_qty THEN
                RAISE EXCEPTION
                    'Insufficient stock for SKU: %. Available: %, Requested: %',
                    v_variant.sku, v_variant.stock_quantity, v_qty;
            END IF;

            INSERT INTO order_items
                (order_id, vendor_id, variant_id, quantity, unit_price, commission_pct)
            VALUES
                (v_order_id, v_variant.vendor_id, v_variant_id,
                 v_qty, v_variant.price, v_variant.commission_rate);

            UPDATE product_variants
            SET stock_quantity = stock_quantity - v_qty
            WHERE variant_id = v_variant_id;

            v_total := v_total + (v_variant.price * v_qty);
        END;
        i := i + 2;
    END LOOP;

    -- Apply coupon discount
    IF v_coupon IS NOT NULL THEN
        IF v_total < v_coupon.min_order_value THEN
            RAISE EXCEPTION
                'Order total ₦% is below coupon minimum ₦%',
                v_total, v_coupon.min_order_value;
        END IF;

        IF v_coupon.discount_type = 'Percentage' THEN
            v_discount := v_total * v_coupon.discount_value / 100;
        ELSE
            v_discount := v_coupon.discount_value;
        END IF;

        UPDATE coupons SET use_count = use_count + 1 WHERE code = p_coupon_code;
    END IF;

    UPDATE orders SET total_amount = v_total - v_discount WHERE order_id = v_order_id;

    RAISE NOTICE 'Order % created. Subtotal: ₦%, Discount: ₦%, Total: ₦%',
        v_order_id, v_total, v_discount, v_total - v_discount;
END;
$$;

-- Example usage:
-- CALL place_order(1, '15 Admiralty Way, Lekki', 'Lagos', 'WELCOME10', 1, 1, 6, 2);
