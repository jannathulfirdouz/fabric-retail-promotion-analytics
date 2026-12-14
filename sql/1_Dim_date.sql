DROP TABLE IF EXISTS dbo.dim_date;
CREATE TABLE dbo.dim_date AS
WITH d AS (SELECT n FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) v(n)),
nums AS (SELECT a.n + b.n*10 + c.n*100 AS n FROM d a CROSS JOIN d b CROSS JOIN d c),
dates AS (SELECT n, CAST(DATEADD(DAY, n, '2018-01-01') AS DATE) AS dt FROM nums WHERE n <= 710)
SELECT
    dt                                                          AS [date],
    n + 1                                                       AS day_no,
    YEAR(dt)                                                    AS [year],
    DATEPART(QUARTER, dt)                                       AS quarter_no,
    MONTH(dt)                                                   AS month_no,
    CAST(DATENAME(MONTH, dt) AS VARCHAR(10))                    AS month_name,
    CAST(CONCAT(YEAR(dt), '-',
         RIGHT('0' + CAST(MONTH(dt) AS VARCHAR(2)), 2)) AS VARCHAR(7)) AS year_month,
    CAST(DATENAME(WEEKDAY, dt) AS VARCHAR(10))                  AS day_name,
    CASE WHEN DATENAME(WEEKDAY, dt) IN ('Saturday','Sunday')
         THEN 1 ELSE 0 END                                      AS is_weekend
FROM dates;
