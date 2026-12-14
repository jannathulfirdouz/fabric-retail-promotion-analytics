DROP TABLE IF EXISTS dbo.dim_product;
CREATE TABLE dbo.dim_product AS
SELECT product_id,
       COALESCE(department, 'Unknown')         AS department,
       COALESCE(commodity_desc, 'Unknown')     AS commodity,
       COALESCE(sub_commodity_desc, 'Unknown') AS sub_commodity,
       COALESCE(brand, 'Unknown')              AS brand_type,   -- National or Private
       manufacturer,
       pack_size
FROM LH_Silver.dbo.silver_products;

DROP TABLE IF EXISTS dbo.dim_store;
CREATE TABLE dbo.dim_store AS
SELECT store_id FROM LH_Silver.dbo.silver_transactions
UNION
SELECT store_id FROM LH_Silver.dbo.silver_causal;

DROP TABLE IF EXISTS dbo.dim_campaign;
CREATE TABLE dbo.dim_campaign AS
SELECT campaign, campaign_type, start_date, end_date, duration_days
FROM LH_Silver.dbo.silver_campaigns;