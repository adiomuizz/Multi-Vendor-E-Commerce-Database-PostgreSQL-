-- ============================================================
-- FILE: sql/analytics/06_analytics.sql
-- 5 Business Intelligence Queries
-- ============================================================

-- ------------------------------------------------------------
-- Q1: Vendor Scoreboard — GMV, earnings, rating, disputes
-- ------------------------------------------------------------
WITH vendor_metrics AS (
    SELECT
        v.vendor_id,
        v.company_name                                          AS shop_name,
        v.rating,
        v.comission_rate,
        COUNT(DISTINCT oi.order_id)                             AS orders,
        SUM(oi.line_total)                                      AS gmv,
        SUM(oi.venodor_amount)                                  AS net_earnings,
        SUM(oi.comission_amount)                                AS platform_earned,
        COUNT(CASE WHEN oi.item_status = 'Delivered' THEN 1 END) AS delivered,
        COUNT(CASE WHEN oi.item_status = 'Refunded'  THEN 1 END) AS returns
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
    COALESCE(vm.gmv, 0)           AS gmv,
    COALESCE(vm.net_earnings, 0)  AS net_earnings,
    COALESCE(vm.platform_earned, 0) AS platform_earned,
    COALESCE(dc.disputes, 0)      AS disputes,
    COALESCE(ROUND(vm.returns * 100.0 / NULLIF(vm.delivered + vm.returns, 0), 1), 0) AS return_rate_pct,
    RANK() OVER (ORDER BY vm.gmv DESC) AS gmv_rank
FROM vendor_metrics vm
LEFT JOIN dispute_counts dc ON vm.vendor_id = dc.vendor_id
ORDER BY gmv_rank;


-- ------------------------------------------------------------
-- Q2: Customer RFM Analysis — Marketing Segmentation
-- ------------------------------------------------------------
WITH rfm_base AS (
    SELECT
        c.customer_id,
        c.full_name,
        c.city,
        MAX(o.order_date)          AS last_order_date,
        COUNT(DISTINCT o.order_id) AS frequency,
        SUM(o.total_amount)        AS monetary
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.status NOT IN ('Cancelled')
    GROUP BY c.customer_id, c.full_name, c.city
),
rfm_scored AS (
    SELECT *,
        EXTRACT(DAY FROM NOW() - last_order_date)     AS recency_days,
        NTILE(5) OVER (ORDER BY last_order_date DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC)        AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC)         AS m_score
    FROM rfm_base
)
SELECT
    full_name, city,
    recency_days, frequency, monetary,
    r_score, f_score, m_score,
    r_score + f_score + m_score AS rfm_total,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 3                  THEN 'Loyal Customers'
        WHEN r_score >= 4 AND f_score <= 2                  THEN 'Recent Buyers'
        WHEN r_score <= 2 AND m_score >= 4                  THEN 'At-Risk VIPs'
        WHEN r_score <= 2 AND f_score <= 2                  THEN 'Lost Customers'
        ELSE                                                     'Potential Loyalists'
    END AS segment
FROM rfm_scored
ORDER BY rfm_total DESC;


-- ------------------------------------------------------------
-- Q3: Category Performance — GMV, avg order value, top vendor
-- ------------------------------------------------------------
WITH cat_stats AS (
    SELECT
        c.category_name,
        COUNT(DISTINCT oi.order_id)     AS orders,
        SUM(oi.line_total)              AS gmv,
        ROUND(AVG(oi.line_total), 0)    AS avg_line_value,
        COUNT(DISTINCT p.vendor_id)     AS active_vendors
    FROM order_items oi
    JOIN product_variants pv ON oi.variant_id  = pv.variant_id
    JOIN products         p  ON pv.product_id  = p.product_id
    JOIN categories       c  ON p.category_id  = c.category_id
    GROUP BY c.category_id, c.category_name
),
top_vendor_per_cat AS (
    SELECT DISTINCT ON (c.category_id)
        c.category_name,
        v.company_name AS top_vendor
    FROM order_items oi
    JOIN product_variants pv ON oi.variant_id  = pv.variant_id
    JOIN products         p  ON pv.product_id  = p.product_id
    JOIN categories       c  ON p.category_id  = c.category_id
    JOIN vendors          v  ON p.vendor_id     = v.vendor_id
    GROUP BY c.category_id, c.category_name, v.vendor_id, v.company_name
    ORDER BY c.category_id, SUM(oi.line_total) DESC
)
SELECT
    cs.*,
    tv.top_vendor,
    RANK() OVER (ORDER BY cs.gmv DESC) AS gmv_rank
FROM cat_stats cs
LEFT JOIN top_vendor_per_cat tv ON cs.category_name = tv.category_name
ORDER BY gmv_rank;


-- ------------------------------------------------------------
-- Q4: Low Stock Alert with Days-of-Inventory Estimate
-- ------------------------------------------------------------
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
    pv.stock_quantity                                                        AS current_stock,
    v.company_name                                                           AS vendor,
    ROUND(dv.units_per_day, 2)                                              AS daily_sales_rate,
    ROUND(pv.stock_quantity / NULLIF(dv.units_per_day, 0), 0)              AS days_of_inventory,
    CASE
        WHEN pv.stock_quantity = 0                                          THEN 'OUT OF STOCK'
        WHEN pv.stock_quantity / NULLIF(dv.units_per_day, 0) <= 7          THEN 'Critical — Restock Now'
        WHEN pv.stock_quantity / NULLIF(dv.units_per_day, 0) <= 30         THEN 'Low — Restock Soon'
        ELSE                                                                     'OK'
    END AS stock_status
FROM product_variants pv
JOIN products p ON pv.product_id  = p.product_id
JOIN vendors  v ON p.vendor_id    = v.vendor_id
LEFT JOIN daily_velocity dv ON pv.variant_id = dv.variant_id
ORDER BY days_of_inventory NULLS FIRST;


-- ------------------------------------------------------------
-- Q5: Dispute Resolution Report — SLA Tracking
-- ------------------------------------------------------------
SELECT
    d.dispute_id,
    c.full_name                                                              AS customer,
    v.company_name                                                           AS vendor,
    d.reason,
    d.status,
    d.raised_at,
    d.resolved_at,
    EXTRACT(DAY FROM COALESCE(d.resolved_at, NOW()) - d.raised_at)          AS age_days,
    CASE
        WHEN d.status IN ('Resolved Buyer','Resolved Seller','Closed')      THEN 'Resolved'
        WHEN EXTRACT(DAY FROM NOW() - d.raised_at) > 7                     THEN 'Overdue — SLA Breached'
        WHEN EXTRACT(DAY FROM NOW() - d.raised_at) > 3                     THEN 'Approaching SLA'
        ELSE                                                                     'Within SLA'
    END AS sla_status
FROM disputes d
JOIN order_items oi ON d.item_id    = oi.order_item_id
JOIN customers   c  ON d.raised_by  = c.customer_id
JOIN vendors     v  ON oi.vendor_id = v.vendor_id
ORDER BY d.raised_at DESC;
