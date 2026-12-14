DROP TABLE IF EXISTS dbo.fact_campaign_reach;
CREATE TABLE dbo.fact_campaign_reach AS
SELECT household_key, campaign
FROM LH_Silver.dbo.silver_campaign_households;

DROP TABLE IF EXISTS dbo.fact_coupon_redemption;
CREATE TABLE dbo.fact_coupon_redemption AS
SELECT household_key, campaign, coupon_upc, redeem_date
FROM LH_Silver.dbo.silver_coupon_redemptions;