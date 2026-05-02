-- ============================================================
-- FILE: sql/procedures/04_vendor_payout.sql
-- Calculates and queues vendor payouts for a given period.
-- ============================================================
CREATE OR REPLACE PROCEDURE process_vendor_payout(
    p_vendor_id    INT,
    p_period_start DATE,
    p_period_end   DATE
)
LANGUAGE plpgsql AS $$
DECLARE
    v_gross      DECIMAL;
    v_commission DECIMAL;
    v_net        DECIMAL;
    v_existing   INT;
BEGIN
    -- Guard against duplicate payouts
    SELECT COUNT(*) INTO v_existing
    FROM vendor_payouts
    WHERE vendor_id    = p_vendor_id
      AND period_start = p_period_start
      AND status NOT IN ('Failed');

    IF v_existing > 0 THEN
        RAISE EXCEPTION
            'Payout already exists for vendor % in this period', p_vendor_id;
    END IF;

    -- Aggregate delivered earnings in the period
    SELECT
        COALESCE(SUM(oi.line_total),       0),
        COALESCE(SUM(oi.comission_amount), 0),
        COALESCE(SUM(oi.venodor_amount),   0)
    INTO v_gross, v_commission, v_net
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    WHERE oi.vendor_id   = p_vendor_id
      AND oi.item_status = 'Delivered'
      AND o.order_date BETWEEN p_period_start AND p_period_end;

    IF v_net = 0 THEN
        RAISE NOTICE 'No delivered earnings for vendor % in this period', p_vendor_id;
        RETURN;
    END IF;

    INSERT INTO vendor_payouts
        (vendor_id, period_start, period_end,
         gross_sales, comission_deducted, net_payout, amount, status)
    VALUES
        (p_vendor_id, p_period_start, p_period_end,
         v_gross, v_commission, v_net, v_net, 'Pending');

    RAISE NOTICE 'Payout queued for vendor %: Gross=₦%, Commission=₦%, Net=₦%',
        p_vendor_id, v_gross, v_commission, v_net;
END;
$$;

-- Example usage:
-- CALL process_vendor_payout(1, '2026-01-01', '2026-01-31');
