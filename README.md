# MySQL | Insurance Claims Analysis

**Aashish Yadav · SQL portfolio**

The MySQL component of my [AegisLife Risk Analytics & Claims Intelligence capstone](https://github.com/aashishya9av/AegisLife-Risk-Analytics-and-Claims-Intelligence).

## Project objective

Design a relational insurance database, validate and load cleaned source records, and analyze claims, policies, risk and regional performance.

## SQL skills demonstrated

- DDL: relational schema, primary/foreign keys and check constraints
- CSV ingestion with `LOAD DATA INFILE`
- Data integrity checks and referential validation
- Joins, aggregations, grouping, conditional expressions and analytical queries
- Views that support Power BI reporting and KPI reconciliation

## Files

| File | Purpose |
| --- | --- |
| [Project_3_AEGIS.sql](Project_3_AEGIS.sql) | Combined schema, import, validation, analysis and source views |
| [PowerBI_KPI_Check.sql](verification/PowerBI_KPI_Check.sql) | Cross-check overall and regional KPIs |
| [expected_powerbi_kpis.csv](verification/expected_powerbi_kpis.csv) | Aggregate reference values calculated offline |

## Project scope and findings

Five linked tables contain 23,802 loaded records, including 6,000 customers, 9,500 policies and 4,782 claims. Offline reference KPIs show a 64.24% claim approval rate, a 5.90% fraud-flag rate and a 15.95% policy lapse rate. The estimated loss ratio is 541.79% (approved claim amount divided by estimated earned premium through 31 October 2025; not a verified accounting loss ratio).

## How to run

1. Use MySQL 8.0.16+ on a dedicated training instance.
2. Run Section 1 to create the database and schema. Set up a locally scoped account if needed; do not commit passwords.
3. With authorized cleaned CSVs, update the example import paths and execute Section 2. It replaces data in the project tables; never run it against production tables.
4. Execute Sections 3–5 for data checks, analysis and reporting views.
5. Run the KPI check query after loading and compare with the aggregate reference CSV.

The original row-level insurance CSVs are not included for privacy. The script requires your authorized source data for complete reproduction. The reference results were calculated offline; live MySQL execution has not been independently verified.

