-- ============================================================
-- FILE: sql/triggers/05_triggers.sql
-- 4 Business-Logic Triggers
-- ============================================================

-- ------------------------------------------------------------
-- TRIGGER 1: Auto-update vendor rating on every new review
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION update_vendor_rating()
RETURNS TRIGGER AS $$
DECLARE
    v_vendor_id  INT;
    v_new_rating DECIMAL;
BEGIN
    SELECT oi.vendor_id INTO v_vendor_id
    FROM order_items oi
    WHERE oi.order_item_id = NEW.item_id;

    SELECT ROUND(AVG(r.rating), 2) INTO v_new_rating
    FROM reviews r
    JOIN order_items oi ON r.item_id = oi.order_item_id
    WHERE oi.vendor_id = v_vendor_id;

    UPDATE vendors SET rating = v_new_rating WHERE vendor_id = v_vendor_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_update_vendor_rating
AFTER INSERT OR UPDATE ON reviews
FOR EACH ROW EXECUTE FUNCTION update_vendor_rating();


-- ------------------------------------------------------------
-- TRIGGER 2: Block unverified reviews (item must be Delivered)
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION check_review_eligibility()
RETURNS TRIGGER AS $$
DECLARE
    v_status VARCHAR;
BEGIN
    SELECT item_status INTO v_status
    FROM order_items
    WHERE order_item_id = NEW.item_id
      AND order_id IN (
          SELECT order_id FROM orders WHERE customer_id = NEW.customer_id
      );

    IF NOT FOUND OR v_status <> 'Delivered' THEN
        RAISE EXCEPTION 'You can only review items that have been delivered to you.';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_review_eligibility
BEFORE INSERT ON reviews
FOR EACH ROW EXECUTE FUNCTION check_review_eligibility();


-- ------------------------------------------------------------
-- TRIGGER 3: Hold order in Processing when a dispute is raised
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION flag_disputed_order()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE orders
    SET status = 'Processing'
    WHERE order_id = (
        SELECT order_id FROM order_items WHERE order_item_id = NEW.item_id
    )
    AND status = 'Delivered';

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_flag_dispute
AFTER INSERT ON disputes
FOR EACH ROW EXECUTE FUNCTION flag_disputed_order();


-- ------------------------------------------------------------
-- TRIGGER 4: Award loyalty points on delivery (₦1 point per ₦1,000 spent)
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION award_loyalty_points()
RETURNS TRIGGER AS $$
DECLARE
    v_customer_id INT;
    v_points      INT;
BEGIN
    IF NEW.item_status = 'Delivered' AND OLD.item_status <> 'Delivered' THEN
        SELECT o.customer_id INTO v_customer_id
        FROM orders o
        WHERE o.order_id = NEW.order_id;

        v_points := FLOOR(NEW.line_total / 1000);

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
