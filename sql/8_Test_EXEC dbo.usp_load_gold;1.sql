EXEC dbo.usp_load_gold;
SELECT COUNT(*) AS fact_sales_rows FROM dbo.fact_sales;