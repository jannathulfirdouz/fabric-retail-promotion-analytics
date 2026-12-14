# Retail Promotion & Customer Analytics on Microsoft Fabric

End-to-end analytics solution built on **Microsoft Fabric** using the dunnhumby *The Complete Journey* grocery dataset (2.6M transactions, 36.8M promotion records, 2,500 households). The project covers ingestion, a medallion Lakehouse and Warehouse, a star schema, a Direct Lake semantic model with DAX, a 4-page Power BI report, and an automated Data Pipeline.

![Pipeline run](screenshots/pipeline..png)

---

## Business Problem

A grocery retailer spends heavily on in-store displays, weekly mailers, marketing campaigns and coupons, but cannot tell which of these actually drive extra sales and which only discount products customers would have bought anyway. The marketing and category teams need one trusted, automatically refreshed view of **promotion performance** and **customer value** so they can move budget toward what works.

### Business Questions
1. How much more do products sell when they are on display or in a mailer?
2. Which promotion type (display, mailer, or both) gives the highest lift?
3. Which departments respond best and worst to promotion?
4. How concentrated is revenue among the top households?
5. Which customer segments (age, income, household size) are most valuable?
6. Which campaign types reach the most households and get the best coupon redemption?

---

## Architecture

```mermaid
flowchart LR
    A[8 CSV files<br/>OneDrive] --> B[(LH_Bronze<br/>Lakehouse<br/>raw Delta tables)]
    B -->|PySpark notebook| C[(LH_Silver<br/>Lakehouse<br/>cleaned Delta tables)]
    C -->|T-SQL stored procedure| D[(WH_Gold<br/>Warehouse<br/>star schema)]
    D -->|Direct Lake on OneLake| E[SM_Dunnhumby_Retail<br/>Semantic model + DAX]
    E --> F[RPT_Dunnhumby_Retail<br/>Power BI report]
    P{{PL_Dunnhumby_Medallion<br/>Data Pipeline}} -.orchestrates.-> B
    P -.-> C
    P -.-> D
```

| Layer | Fabric item | Tool | Purpose |
|---|---|---|---|
| Bronze | `LH_Bronze` | PySpark (`NB_01_Bronze_Load`) | Raw CSVs loaded as Delta tables with audit columns |
| Silver | `LH_Silver` | PySpark (`NB_02_Silver_Transform`) | Typed, cleaned, real dates, data quality flags |
| Gold | `WH_Gold` | T-SQL (`dbo.usp_load_gold`) | Star schema for reporting |
| Model | `SM_Dunnhumby_Retail` | Direct Lake on OneLake, DAX | 30 business measures |
| Report | `RPT_Dunnhumby_Retail` | Power BI | 4 report pages |
| Orchestration | `PL_Dunnhumby_Medallion` | Data Pipeline | Bronze, Silver, Gold in one run (about 6.5 min) |

![Workspace items](screenshots/Workspace%20item%20list.png)

### Bronze and Silver layers

| LH_Bronze tables | LH_Silver tables |
|---|---|
| ![Bronze tables](screenshots/LH_Brones%20tables.png) | ![Silver tables](screenshots/LH_Sliver%20tables.png) |

**Before and after cleaning** (transactions): raw `DAY` numbers and uppercase columns in Bronze become real dates, `trans_hour` and an `is_valid_sale` flag in Silver.

| Bronze (before) | Silver (after) |
|---|---|
| ![Before](screenshots/LH_Brones%20transcation%20table_before%20clean.png) | ![After](screenshots/LH_Sliver%20transcation%20table_after%20clean.png) |

### Gold layer

![WH_Gold tables](screenshots/WH_Gold%20table%20list.png)

---

## Data

Source: [dunnhumby, The Complete Journey](https://www.dunnhumby.com/source-files/) (via Kaggle).

| Table | Rows |
|---|---|
| transaction_data | 2,595,732 |
| causal_data (display and mailer by product, store, week) | 36,786,524 |
| product | 92,353 |
| coupon | 124,548 |
| campaign_table | 7,208 |
| coupon_redempt | 2,318 |
| hh_demographic | 801 |
| campaign_desc | 30 |

The dataset has no calendar dates, only `DAY` (1 to 711) and `WEEK_NO` (1 to 102). In Silver, `DAY 1` was mapped to **1 Jan 2018**, giving a period of 1 Jan 2018 to 12 Dec 2019.

---

## Data Model (Gold Star Schema)

![Star schema](screenshots/Model%20view.png)

- **Facts:** `fact_sales`, `fact_campaign_reach`, `fact_coupon_redemption`
- **Dimensions:** `dim_date`, `dim_product`, `dim_household`, `dim_store`, `dim_campaign`
- All relationships are many-to-one with single-direction filtering.

![Relationships](screenshots/Relationships.png)

- **Design choice:** instead of loading 36.8M causal rows into the model, promotion flags (`on_display`, `in_mailer`, `is_promoted`) were joined onto each sale in Gold. This keeps the model small and makes promoted vs not promoted comparisons fast.

---

## Data Quality Checks

| Check | Result | Action |
|---|---|---|
| Duplicate transactions | 0 | None needed |
| Orphan products in transactions | 0 | None needed |
| Zero or negative quantity/sales | 18,917 rows (0.7%) | Flagged with `is_valid_sale`, not deleted |
| Households with demographics | 801 of 2,500 (32%) | Kept all households, labelled missing as "Unknown" |
| Quantity in KIOSK-GAS and MISC SALES TRAN | Values up to 89,638 per line (not item counts) | Excluded from unit-based KPIs |

---

## Dashboard

| Page | Answers |
|---|---|
| **Executive Overview** | Sales, baskets, basket value, households, monthly trend, departments, private label share |
| **Promotion Effectiveness** | Sales lift, lift by promotion type, lift by department, promoted sales share over time |
| **Customer Insights** | Top 20% household share, spend by income, age, household size and type |
| **Campaigns & Coupons** | Reach and redemption by campaign type, redemptions over time, reached vs not reached spend |

![Executive Overview](screenshots/Executive%20Oveview.png)
![Promotion Effectiveness](screenshots/Promotion%20Effectiveness.png)
![Customer Insights](screenshots/Customer%20Insights.png)
![Campaigns & Coupons](screenshots/Camaigns%20%26%20Coupons.png)

---

## Key Insights

**Headline KPIs:** $8.06M sales, 276,484 baskets, $29.14 average basket, 2,500 households, 15.3% average discount.

1. **Promotions work.** Products on display or in a mailer sell **20.4% more units** per store per week than when not promoted.
2. **The mailer beats the display.** Display and mailer together give **+28.4%**, mailer only about +22%, display only about +10%.
3. **Promotion is not effective everywhere.** Meat (about +28%), Drug GM and Produce (about +26%) respond strongly, while **Deli (about 0%) and Pastry (about -2%) show no lift**.
   *Recommendation:* shift promotion budget from Deli and Pastry to Meat, Produce and Drug GM.
4. **Revenue is concentrated.** The **top 20% of households generate 53.0% of sales**, so retention of high-value customers matters more than acquisition.
5. **Core customers:** households aged **35 to 44** spend the most ($6.2K each), and basket size grows with household size, from **$27.76 (1 person) to $41.90 (5+)**.
6. **Private label is 27.8%** of sales.
7. **Campaign Type A wins.** It reached the most households (741) and has a **37.1% redemption rate**, about double Type B (18.3%) and three times Type C (12.2%).
8. **Correlation is not causation.** Campaign-reached households spend **4.4x more** than non-reached households, but this mostly reflects the retailer **targeting its best customers** (selection bias), not proven campaign impact. A holdout control group would be needed to measure true impact.

---

## Notable DAX

```dax
Sales Lift % =
DIVIDE ( [Avg Weekly Units Promoted] - [Avg Weekly Units Not Promoted],
         [Avg Weekly Units Not Promoted] )

Avg Weekly Units Promoted =
CALCULATE (
    AVERAGEX (
        SUMMARIZE ( fact_sales, fact_sales[product_id], fact_sales[store_id], fact_sales[week_no] ),
        CALCULATE ( SUM ( fact_sales[quantity] ) ) ),
    fact_sales[is_promoted] = 1,
    fact_sales[is_valid_sale] = 1,
    KEEPFILTERS ( NOT dim_product[department] IN { "KIOSK-GAS", "MISC SALES TRAN" } ) )

Top 20% Household Sales Share =
VAR hh = ADDCOLUMNS ( VALUES ( dim_household[household_key] ), "@sales", [Total Sales] )
VAR topHH = TOPN ( ROUND ( COUNTROWS ( hh ) * 0.2, 0 ), hh, [@sales], DESC )
RETURN DIVIDE ( SUMX ( topHH, [@sales] ), SUMX ( hh, [@sales] ) )
```

All 30 measures are in [`dax/measures.dax`](dax/measures.dax).

![DAX query view](screenshots/DAX%20measeaue%20screenshot.png)

---

## Challenges and How I Solved Them

| Challenge | Solution |
|---|---|
| First Sales Lift result was **-98.8%** | Profiled quantity by department and found fuel and misc transactions store non-unit quantities. Excluded them from unit KPIs, giving a realistic +20.4%. |
| Every department showed the **same lift** | The `CALCULATE` filter was overwriting the department filter. Wrapped it in `KEEPFILTERS` so slicers and visuals filter correctly. |
| **Ambiguous relationship paths** between two fact tables | Traced a bidirectional relationship and one created in reverse. Rebuilt relationships with **TMDL** to guarantee many-to-one, single direction. |
| Warehouse rejected `nvarchar` | Fabric Warehouse does not support `nvarchar`, so `DATENAME()` output was cast to `VARCHAR`. |
| Pipeline failed with **Forbidden / InsufficientPrivileges** | The workspace identity had no workspace role. Assigned it the **Contributor** role (least privilege) and the pipeline ran successfully. |
| Re-running Gold could break the semantic model | Used **TRUNCATE + INSERT** in a stored procedure instead of DROP + CREATE, so tables keep their identity and the Direct Lake model keeps working. |

---

## Limitations and Next Steps

- Sales Lift compares promoted and non-promoted weeks across all products. A stricter **v2** would compare the **same products** against their own non-promoted weeks.
- Weeks with zero sales do not appear in the data, so lift is measured only on weeks with at least one sale.
- Campaign impact needs a **before/after** or **control group** analysis to separate targeting from effect.
- In production: apply the tenant service principal setting to a **security group** only, schedule the pipeline, and add row-level security.

---

## Repository Structure

```
fabric-retail-promotion-analytics/
├── Notebooks/
│   ├── NB_01_Bronze_Load.ipynb
│   └── NB_02_Silver_Transform.ipynb
├── sql/
│   ├── 1_Dim_date.sql ... 6_Check everything.sql   (Gold star schema build)
│   ├── 7_dbo.usp_load_gold.sql                     (repeatable Gold load)
│   └── 8_Test_EXEC dbo.usp_load_gold.sql
├── dax/
│   ├── measures.dax
│   └── SM_Dunnhumby_Retail.tmdl
├── report/
│   └── RPT_Dunnhumby_Retail.pdf
├── screenshots/
└── README.md
```

## Tech Stack

Microsoft Fabric (Lakehouse, Warehouse, Data Pipeline, Direct Lake), PySpark, Delta Lake, T-SQL, DAX, TMDL, Power BI.

---

**Author:** Jannathul Firdouz, BI and Data Analyst, Auckland, New Zealand
[GitHub](https://github.com/jannathulfirdouz)
