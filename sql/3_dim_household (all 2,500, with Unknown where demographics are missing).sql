DROP TABLE IF EXISTS dbo.dim_household;
CREATE TABLE dbo.dim_household AS
SELECT h.household_key,
       CASE WHEN d.household_key IS NULL THEN 0 ELSE 1 END AS has_demographics,
       COALESCE(d.age_desc, 'Unknown')            AS age_group,
       COALESCE(d.income_desc, 'Unknown')         AS income_band,
       COALESCE(d.marital_status, 'Unknown')      AS marital_status,
       COALESCE(d.homeowner_desc, 'Unknown')      AS homeowner,
       COALESCE(d.hh_comp_desc, 'Unknown')        AS household_composition,
       COALESCE(d.household_size_desc, 'Unknown') AS household_size,
       COALESCE(d.kid_category_desc, 'Unknown')   AS kids
FROM (SELECT DISTINCT household_key FROM LH_Silver.dbo.silver_transactions) h
LEFT JOIN LH_Silver.dbo.silver_households d
       ON h.household_key = d.household_key;