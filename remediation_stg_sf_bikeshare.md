# Remediation Summary: `sf_bikeshare` Staging Layer

**References:**
- Project rules: [`AGENTS.md`](AGENTS.md)
- Baseline audit: [`audit_stg_sf_bikeshare.md`](audit_stg_sf_bikeshare.md)
- Handoff spec: [`specs/handoff_stg_sf_bikeshare.md`](specs/handoff_stg_sf_bikeshare.md)
- Schema contract: [`specs/sf_bikeshare_schemas.txt`](specs/sf_bikeshare_schemas.txt)

**Post-Remediation Verdict: `PASS`**

---

## Approved Implementation Decisions

Before modifying files or materializing BigQuery relations, the following decisions were confirmed:

1. **Test Suite Scope (`Blocking Failure 2`)**: Retain the 5 schema-backed `not_null` tests (`is_nullable = NO`) plus the 2 primary-key `unique` tests (`trip_id`, `station_id`), and remove all 13 `not_null` tests on `is_nullable = YES` columns.
2. **Spec Contradiction (`Blocking Failure 3`)**: Update `specs/handoff_stg_sf_bikeshare.md` to fix the line 7 output path/filename contradiction (`drafts/schema.yml`, `stg_bikeshare_station__info.sql`) and line 3 input filename typos, keeping `schema.yml` exclusively in `models/staging/sf_bikeshare/`.
3. **BigQuery Materialization & Test Execution (`Blocking Failure 1`)**: Materialize the two staging views in `learn-terraform-492418.dbt_sf_bikeshare` via `dbt run --select staging.sf_bikeshare` and execute `dbt test --select staging.sf_bikeshare`.

---

## Audit Resolution Scorecard

| Audit Item | Original Status | Resolution | Post-Remediation Status |
| :--- | :---: | :--- | :---: |
| **Blocking Failure 1:** Unexecuted test suite (`0/20` executed) | **FAIL** | Materialized both staging views via `dbt run` and executed `dbt test --select staging.sf_bikeshare` (`7/7` passed). | **PASS** |
| **Blocking Failure 2:** `13` `not_null` tests on `is_nullable = YES` columns + `2` unverified `unique` tests | **FAIL** | Removed all `13` `not_null` tests on nullable columns; verified all `5` schema-backed `not_null` tests and `2` primary-key `unique` tests against BigQuery via `dbt test`. | **PASS** |
| **Blocking Failure 3:** Output path contradiction (`drafts/schema.yml` vs `models/staging/sf_bikeshare/schema.yml`) | **FAIL** | Updated `specs/handoff_stg_sf_bikeshare.md` so Goal, Inputs, and Output Format all align with `models/staging/sf_bikeshare/` and `specs/sf_bikeshare_schemas.txt`. | **PASS** |
| **Warning:** Redundant `config(materialized = 'view')` in staging SQL | Warning | Removed `config(...)` blocks from both staging `.sql` files (`dbt_project.yml` owns staging materialization). | **CLEARED** |
| **Warning:** No-op casts & `trim()` without `nullif(..., '')` (including on PKs) | Warning | Removed all no-op casts, left PK strings (`trip_id`, `station_id`) untouched, kept `INT64 -> STRING` casts on `start_station_id` and `end_station_id`, and applied `nullif(trim(...), '')` to all non-key `STRING` columns. | **CLEARED** |
| **Warning:** Hardcoded row counts & unverified profiling prose | Warning | Removed hardcoded row counts in `sf_bikeshare_sources.yml` and unverified profiling statistics in `schema.yml`. | **CLEARED** |
| **Warning:** `in PST (TIMESTAMP)` descriptions | Warning | Updated `start_date` and `end_date` descriptions in both `sf_bikeshare_sources.yml` and `schema.yml` to accurately document BigQuery `TIMESTAMP` as UTC. | **CLEARED** |

---

## File-by-File Changes

### 1. `models/staging/sf_bikeshare/stg_bikeshare__trips.sql`
- Removed redundant `{{ config(materialized = 'view') }}` block.
- Removed no-op casts on `trip_id`, `duration_sec`, `start_date`, `end_date`, `bike_number`, coordinates, `member_birth_year`, and string columns.
- Preserved primary key `trip_id` without trimming.
- Preserved required `INT64` to `STRING` casts on `start_station_id` and `end_station_id`.
- Applied `nullif(trim(...), '')` to all non-key `STRING` columns:
  - `start_station_name`
  - `end_station_name`
  - `zip_code`
  - `subscriber_type`
  - `c_subscription_type`
  - `member_gender`
  - `bike_share_for_all_trip`
- Kept explicit column selection (no `SELECT *`) and zero joins.

### 2. `models/staging/sf_bikeshare/stg_bikeshare__station_info.sql`
- Removed redundant `{{ config(materialized = 'view') }}` block.
- Removed no-op casts on `station_id`, `lat`, `lon`, `region_id`, `capacity`, `eightd_has_key_dispenser`, `has_kiosk`, and string columns.
- Preserved primary key `station_id` without trimming.
- Applied `nullif(trim(...), '')` to all non-key `STRING` columns:
  - `name`
  - `short_name`
  - `rental_methods`
  - `external_id`
- Kept explicit column selection (no `SELECT *`) and zero joins.

### 3. `models/staging/sf_bikeshare/sf_bikeshare_sources.yml`
- Removed hardcoded row counts (`1,947,417 rows` and `472 rows`) from table descriptions.
- Corrected `start_date` and `end_date` descriptions from `in PST (TIMESTAMP)` to `in UTC (TIMESTAMP)`.

### 4. `models/staging/sf_bikeshare/schema.yml`
- Removed the 13 `not_null` tests targeting `is_nullable = YES` columns:
  - `stg_bikeshare__trips`: `duration_sec`, `start_date`, `start_station_name`, `start_station_id`, `end_date`, `end_station_name`, `end_station_id`, `bike_number`, `subscriber_type`
  - `stg_bikeshare__station_info`: `short_name`, `capacity`, `has_kiosk`, `station_geom`
- Retained the 7 verified `data_tests`:
  - `stg_bikeshare__trips.trip_id`: `unique`, `not_null`
  - `stg_bikeshare__station_info.station_id`: `unique`, `not_null`
  - `stg_bikeshare__station_info.name`: `not_null`
  - `stg_bikeshare__station_info.lat`: `not_null`
  - `stg_bikeshare__station_info.lon`: `not_null`
- Removed unverified profiling stats from column descriptions (`duration_sec`, `region_id`, `rental_methods`, `external_id`, `eightd_has_key_dispenser`).
- Corrected `start_date` and `end_date` descriptions from `in PST (TIMESTAMP)` to `in UTC (TIMESTAMP)`.
- Fixed stale `stg_bikeshare_station__info` references to `stg_bikeshare__station_info`.
- Updated model and column descriptions to accurately reflect `nullif(trim(...), '')` cleaning on non-key strings and untouched primary key strings.

### 5. `specs/handoff_stg_sf_bikeshare.md`
- Fixed line 1 duplicate folder wording (`models/staging/sf_bikeshare`).
- Fixed line 3 input filename typos (`specs/handoff_stg_sf_bikeshare.md` and `specs/sf_bikeshare_schemas.txt`).
- Updated line 7 output format to match actual project paths and `AGENTS.md` naming conventions:
  - `models/staging/sf_bikeshare/stg_bikeshare__trips.sql`
  - `models/staging/sf_bikeshare/stg_bikeshare__station_info.sql`
  - `models/staging/sf_bikeshare/schema.yml`

---

## Automatic Cleaning & Optimization Summary

- **Automatic Cleaning (`stg_bikeshare__trips`)**: Applied `nullif(trim(...), '')` to `start_station_name`, `end_station_name`, `zip_code`, `subscriber_type`, `c_subscription_type`, `member_gender`, and `bike_share_for_all_trip` so leading/trailing whitespace is stripped and empty/whitespace-only strings become `NULL`. Preserved `trip_id` as-is and kept explicit `cast(... as string)` on `start_station_id` and `end_station_id`.
- **Automatic Cleaning (`stg_bikeshare__station_info`)**: Applied `nullif(trim(...), '')` to `name`, `short_name`, `rental_methods`, and `external_id`. Preserved `station_id` as-is.
- **SQL Optimizations**: Removed redundant no-op `CAST(...)` expressions across both staging models; no subquery or set-operation rewrites applied.

---

## Verification Results

Environment verified via `dbt debug` (`dbt 2.0.13`, target `dev`, BigQuery `learn-terraform-492418.dbt_sf_bikeshare`, location `US`).

### 1. Strict Compilation
```text
$ dbt compile --static-analysis strict
Exit code: 0
Processed: 2 models | 7 tests
Summary: 9 total | 9 success
```

### 2. Staging View Materialization
```text
$ dbt run --select staging.sf_bikeshare
Exit code: 0
Succeeded model dbt_sf_bikeshare.stg_bikeshare__trips (view)
Succeeded model dbt_sf_bikeshare.stg_bikeshare__station_info (view)
Processed: 2 models | Summary: 2 total | 2 success
```

### 3. dbt Test Suite Execution
```text
$ dbt test --select staging.sf_bikeshare
Exit code: 0
Processed: 7 tests | Summary: 7 total | 7 success
```

| Test | Model | Column | Result |
| :--- | :--- | :--- | :---: |
| `not_null_stg_bikeshare__trips_trip_id` | `stg_bikeshare__trips` | `trip_id` | **PASS** |
| `unique_stg_bikeshare__trips_trip_id` | `stg_bikeshare__trips` | `trip_id` | **PASS** |
| `not_null_stg_bikeshare__station_info_station_id` | `stg_bikeshare__station_info` | `station_id` | **PASS** |
| `unique_stg_bikeshare__station_info_station_id` | `stg_bikeshare__station_info` | `station_id` | **PASS** |
| `not_null_stg_bikeshare__station_info_name` | `stg_bikeshare__station_info` | `name` | **PASS** |
| `not_null_stg_bikeshare__station_info_lat` | `stg_bikeshare__station_info` | `lat` | **PASS** |
| `not_null_stg_bikeshare__station_info_lon` | `stg_bikeshare__station_info` | `lon` | **PASS** |
