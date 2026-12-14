SELECT 'dim_date' AS tbl, COUNT(*) AS row_count FROM dbo.dim_date
UNION ALL SELECT 'dim_product', COUNT(*) FROM dbo.dim_product
UNION ALL SELECT 'dim_store', COUNT(*) FROM dbo.dim_store
UNION ALL SELECT 'dim_campaign', COUNT(*) FROM dbo.dim_campaign
UNION ALL SELECT 'dim_household', COUNT(*) FROM dbo.dim_household
UNION ALL SELECT 'fact_sales', COUNT(*) FROM dbo.fact_sales
UNION ALL SELECT 'fact_campaign_reach', COUNT(*) FROM dbo.fact_campaign_reach
UNION ALL SELECT 'fact_coupon_redemption', COUNT(*) FROM dbo.fact_coupon_redemption;

-- how many sales happened while the product was promoted?
SELECT is_promoted, COUNT(*) AS lines, SUM(sales_value) AS sales
FROM dbo.fact_sales
GROUP BY is_promoted;