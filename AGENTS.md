# Project Rules

## Commands
- dbt compile --static-analysis strict
- dbt build --select ...

## Stack
- BigQuery (US)
- dbt version: 2.0.13
- dataset: `bigquery-public-data.san_francisco_bikeshare`
- data_tests: syntax

## Naming Rules
- Staging: `models/staging/sf_bikeshare/stg_bikeshare__<entity>.sql`
- Marts: `models/marts/<dim|fct>_<entity>.sql`


## Always / Ask first / Never boundaries

- Always: Separate sf_bikeshare_sources.yml from schema.yml; explicit columns (no SELECT *); cast foreign-key IDs only when needed to align with the referenced primary key type (e.g., INT64 station IDs in trips to STRING); clean non-key strings with nullif(trim(...), ''); avoid no-op casts; document BigQuery TIMESTAMP accurately as UTC; compile after SQL edits. 

- Ask first: Before modifying `models/marts/` without an approved design spec in `specs/profiling_marts.md`; before adding `not_null` or `unique` tests on nullable/unverified columns; before renaming source columns in staging.

- Never: Invent row counts or unverified profiling stats in descriptions, declare unexecuted tests as passing, or comment out failing tests; No joins in staging; No `config(materialized=...)` blocks inside staging `.sql` files, because `dbt_project.yml` owns staging materialization.

## Verification
No task is complete until `dbt compile --static-analysis strict` exits 0 (and `dbt build --select ...` exits 0 once materialization is approved).
