DROP TABLE IF EXISTS dbo.fact_sales;
CREATE TABLE dbo.fact_sales AS
WITH promo AS (
    SELECT product_id, store_id, week_no,
           MAX(CASE WHEN is_display = 1 THEN 1 ELSE 0 END) AS on_display,
           MAX(CASE WHEN is_mailer  = 1 THEN 1 ELSE 0 END) AS in_mailer
    FROM LH_Silver.dbo.silver_causal
    GROUP BY product_id, store_id, week_no
)
SELECT t.basket_id, t.household_key, t.product_id, t.store_id,
       t.trans_date, t.week_no, t.trans_hour,
       t.quantity, t.sales_value,
       t.retail_disc, t.coupon_disc, t.coupon_match_disc,
       -- discounts are stored as negatives, so subtracting gives the regular shelf value
       CAST(t.sales_value - t.retail_disc - t.coupon_match_disc AS DECIMAL(12,2)) AS shelf_value,
       CAST(-(t.retail_disc + t.coupon_disc + t.coupon_match_disc) AS DECIMAL(12,2)) AS total_discount,
       COALESCE(p.on_display, 0) AS on_display,
       COALESCE(p.in_mailer, 0)  AS in_mailer,
       CASE WHEN p.on_display = 1 OR p.in_mailer = 1 THEN 1 ELSE 0 END AS is_promoted,
       CASE WHEN t.is_valid_sale = 1 THEN 1 ELSE 0 END AS is_valid_sale
FROM LH_Silver.dbo.silver_transactions t
LEFT JOIN promo p
       ON  t.product_id = p.product_id
       AND t.store_id   = p.store_id
       AND t.week_no    = p.week_no;