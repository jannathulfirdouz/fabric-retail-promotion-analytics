CREATE OR ALTER PROCEDURE dbo.usp_load_gold
AS
BEGIN
    -- dimensions
    TRUNCATE TABLE dbo.dim_product;
    INSERT INTO dbo.dim_product (product_id, department, commodity, sub_commodity, brand_type, manufacturer, pack_size)
    SELECT product_id, COALESCE(department,'Unknown'), COALESCE(commodity_desc,'Unknown'),
           COALESCE(sub_commodity_desc,'Unknown'), COALESCE(brand,'Unknown'), manufacturer, pack_size
    FROM LH_Silver.dbo.silver_products;

    TRUNCATE TABLE dbo.dim_store;
    INSERT INTO dbo.dim_store (store_id)
    SELECT store_id FROM LH_Silver.dbo.silver_transactions
    UNION
    SELECT store_id FROM LH_Silver.dbo.silver_causal;

    TRUNCATE TABLE dbo.dim_campaign;
    INSERT INTO dbo.dim_campaign (campaign, campaign_type, start_date, end_date, duration_days)
    SELECT campaign, campaign_type, start_date, end_date, duration_days
    FROM LH_Silver.dbo.silver_campaigns;

    TRUNCATE TABLE dbo.dim_household;
    INSERT INTO dbo.dim_household (household_key, has_demographics, age_group, income_band, marital_status,
                                   homeowner, household_composition, household_size, kids)
    SELECT h.household_key,
           CASE WHEN d.household_key IS NULL THEN 0 ELSE 1 END,
           COALESCE(d.age_desc,'Unknown'), COALESCE(d.income_desc,'Unknown'),
           COALESCE(d.marital_status,'Unknown'), COALESCE(d.homeowner_desc,'Unknown'),
           COALESCE(d.hh_comp_desc,'Unknown'), COALESCE(d.household_size_desc,'Unknown'),
           COALESCE(d.kid_category_desc,'Unknown')
    FROM (SELECT DISTINCT household_key FROM LH_Silver.dbo.silver_transactions) h
    LEFT JOIN LH_Silver.dbo.silver_households d ON h.household_key = d.household_key;

    -- facts
    TRUNCATE TABLE dbo.fact_sales;
    WITH promo AS (
        SELECT product_id, store_id, week_no,
               MAX(CASE WHEN is_display = 1 THEN 1 ELSE 0 END) AS on_display,
               MAX(CASE WHEN is_mailer  = 1 THEN 1 ELSE 0 END) AS in_mailer
        FROM LH_Silver.dbo.silver_causal
        GROUP BY product_id, store_id, week_no
    )
    INSERT INTO dbo.fact_sales (basket_id, household_key, product_id, store_id, trans_date, week_no, trans_hour,
                                quantity, sales_value, retail_disc, coupon_disc, coupon_match_disc,
                                shelf_value, total_discount, on_display, in_mailer, is_promoted, is_valid_sale)
    SELECT t.basket_id, t.household_key, t.product_id, t.store_id, t.trans_date, t.week_no, t.trans_hour,
           t.quantity, t.sales_value, t.retail_disc, t.coupon_disc, t.coupon_match_disc,
           CAST(t.sales_value - t.retail_disc - t.coupon_match_disc AS DECIMAL(12,2)),
           CAST(-(t.retail_disc + t.coupon_disc + t.coupon_match_disc) AS DECIMAL(12,2)),
           COALESCE(p.on_display,0), COALESCE(p.in_mailer,0),
           CASE WHEN p.on_display = 1 OR p.in_mailer = 1 THEN 1 ELSE 0 END,
           CASE WHEN t.is_valid_sale = 1 THEN 1 ELSE 0 END
    FROM LH_Silver.dbo.silver_transactions t
    LEFT JOIN promo p
           ON t.product_id = p.product_id AND t.store_id = p.store_id AND t.week_no = p.week_no;

    TRUNCATE TABLE dbo.fact_campaign_reach;
    INSERT INTO dbo.fact_campaign_reach (household_key, campaign)
    SELECT household_key, campaign FROM LH_Silver.dbo.silver_campaign_households;

    TRUNCATE TABLE dbo.fact_coupon_redemption;
    INSERT INTO dbo.fact_coupon_redemption (household_key, campaign, coupon_upc, redeem_date)
    SELECT household_key, campaign, coupon_upc, redeem_date FROM LH_Silver.dbo.silver_coupon_redemptions;
END;