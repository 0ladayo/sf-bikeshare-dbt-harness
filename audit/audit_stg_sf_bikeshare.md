# Strict Pass/Fail Audit: `sf_bikeshare` Staging Layer

**Audit Basis:**
- Handoff spec: [`specs/handoff_stg_sf_bikeshare.md`](specs/handoff_stg_sf_bikeshare.md)
- Schema contract: [`specs/sf_bikeshare_schemas.txt`](specs/sf_bikeshare_schemas.txt)
- Project config: [`dbt_project.yml`](dbt_project.yml)
- Execution logs: [`logs/dbt.log`](logs/dbt.log), [`target/run_results.json`](target/run_results.json)

**Overall Verdict: `FAIL`**

---

## File-Level Scorecard

| File | Verdict | Blocking Failures | Non-Blocking Warnings |
| :--- | :---: | :--- | :--- |
| [`models/staging/sf_bikeshare/sf_bikeshare_sources.yml`](models/staging/sf_bikeshare/sf_bikeshare_sources.yml) | **PASS** | None | Hardcoded row counts (`1,947,417`, `472`); `in PST (TIMESTAMP)` description |
| [`models/staging/sf_bikeshare/stg_bikeshare__trips.sql`](models/staging/sf_bikeshare/stg_bikeshare__trips.sql) | **PASS** | None | Redundant `config(materialized = 'view')`; no-op casts; `trim()` without `nullif(..., '')` |
| [`models/staging/sf_bikeshare/stg_bikeshare_station__info.sql`](models/staging/sf_bikeshare/stg_bikeshare_station__info.sql) | **PASS** | None | Redundant `config(materialized = 'view')`; no-op casts; `trim()` without `nullif(..., '')` |
| [`models/staging/sf_bikeshare/schema.yml`](models/staging/sf_bikeshare/schema.yml) | **FAIL** | 1. `0/20` tests executed (`dbt test` never ran)<br>2. `13` `not_null` tests on `is_nullable = YES` columns + `2` unverified `unique` tests<br>3. Output path mismatch (`drafts/schema.yml` vs `models/staging/sf_bikeshare/schema.yml`) | Unverified profiling prose & `in PST (TIMESTAMP)` description |

---

## Constraint-by-Constraint Audit

| Spec Requirement (`specs/handoff_stg_sf_bikeshare.md`) | Verdict | Evidence |
| :--- | :---: | :--- |
| Staging models for `bikeshare_trips` and `bikeshare_station_info` in `models/staging/sf_bikeshare/` (L1) | **PASS** | `stg_bikeshare__trips.sql` and `stg_bikeshare_station__info.sql` exist in `models/staging/sf_bikeshare/` and match exact filenames in L7. |
| Source config named `sf_bikeshare_sources.yml` in `models/staging/sf_bikeshare/` (L1) | **PASS** | `sf_bikeshare_sources.yml` defines source `sf_bikeshare` (`bigquery-public-data.san_francisco_bikeshare`) with both tables and all 33 columns matching `specs/sf_bikeshare_schemas.txt`. |
| **Explicit column names** (L5) | **PASS** | Zero `SELECT *`. All 21 columns in `stg_bikeshare__trips.sql` (L9–L85) and all 12 columns in `stg_bikeshare_station__info.sql` (L9–L58) are listed explicitly across every CTE and final `SELECT`. |
| **Cast `station_id` in `bikeshare_trips` to `STRING`** (L5) | **PASS** | Both `INT64` station ID columns are explicitly cast to `STRING`: `cast(start_station_id as string)` (L42) and `cast(end_station_id as string)` (L45). |
| **No joining of tables in the staging layer** (L5) | **PASS** | Each model reads from a single `{{ source(...) }}` with zero `JOIN`s, `UNION`s, or cross-table subqueries. |
| **Zero unverified tests** (L5) | **FAIL** | `schema.yml` declares 20 `data_tests` (18 `not_null`, 2 `unique`). `logs/dbt.log` proves `dbt test` was never run; 13 `not_null` tests target `is_nullable = YES` columns and both `unique` tests lack schema or runtime verification. |
| **Output path `drafts/schema.yml`** (L7) vs `models/staging/sf_bikeshare/schema.yml` (L1) | **FAIL** *(Spec Contradiction)* | `schema.yml` is in `models/staging/sf_bikeshare/` (matching Goal L1 and required for dbt discovery under `model-paths: ["models"]`), but `drafts/schema.yml` from Output Format L7 does not exist. |

---

## Detailed File-by-File Findings

### 1. `models/staging/sf_bikeshare/schema.yml` — `FAIL`

#### Blocking Failure 1: Unexecuted Test Suite (`zero unverified tests`)
- `logs/dbt.log` (L426–L744) and `target/run_results.json` prove only `dbt debug`, `dbt compile` (2 models, 20 compiled tests), and `dbt show --limit 3` were executed.
- **`dbt test` (or `dbt build`) has never been executed**, leaving all 20 declared tests unverified against BigQuery.

#### Blocking Failure 2: 15 of 20 Tests Lack Schema Backing in `specs/sf_bikeshare_schemas.txt`

| Model | Column | Declared Test(s) | Schema `is_nullable` | Strict Status |
| :--- | :--- | :--- | :---: | :--- |
| `stg_bikeshare__trips` | `trip_id` (L16–L18) | `unique`, `not_null` | `NO` (L14) | `not_null`: schema-backed (unexecuted)<br>`unique`: **FAIL** (unverified) |
| `stg_bikeshare__trips` | `duration_sec` (L24–L25) | `not_null` | `YES` (L15) | **FAIL** (nullable & unverified) |
| `stg_bikeshare__trips` | `start_date` (L30–L31) | `not_null` | `YES` (L16) | **FAIL** (nullable & unverified) |
| `stg_bikeshare__trips` | `start_station_name` (L36–L37) | `not_null` | `YES` (L17) | **FAIL** (nullable & unverified) |
| `stg_bikeshare__trips` | `start_station_id` (L43–L44) | `not_null` | `YES` (L18) | **FAIL** (nullable & unverified) |
| `stg_bikeshare__trips` | `end_date` (L49–L50) | `not_null` | `YES` (L19) | **FAIL** (nullable & unverified) |
| `stg_bikeshare__trips` | `end_station_name` (L55–L56) | `not_null` | `YES` (L20) | **FAIL** (nullable & unverified) |
| `stg_bikeshare__trips` | `end_station_id` (L62–L63) | `not_null` | `YES` (L21) | **FAIL** (nullable & unverified) |
| `stg_bikeshare__trips` | `bike_number` (L68–L69) | `not_null` | `YES` (L22) | **FAIL** (nullable & unverified) |
| `stg_bikeshare__trips` | `subscriber_type` (L80–L81) | `not_null` | `YES` (L24) | **FAIL** (nullable & unverified) |
| `stg_bikeshare_station__info` | `station_id` (L143–L145) | `unique`, `not_null` | `NO` (L2) | `not_null`: schema-backed (unexecuted)<br>`unique`: **FAIL** (unverified) |
| `stg_bikeshare_station__info` | `name` (L150–L151) | `not_null` | `NO` (L3) | `not_null`: schema-backed (unexecuted) |
| `stg_bikeshare_station__info` | `short_name` (L156–L157) | `not_null` | `YES` (L4) | **FAIL** (nullable & unverified) |
| `stg_bikeshare_station__info` | `lat` (L162–L163) | `not_null` | `NO` (L5) | `not_null`: schema-backed (unexecuted) |
| `stg_bikeshare_station__info` | `lon` (L168–L169) | `not_null` | `NO` (L6) | `not_null`: schema-backed (unexecuted) |
| `stg_bikeshare_station__info` | `capacity` (L184–L185) | `not_null` | `YES` (L9) | **FAIL** (nullable & unverified) |
| `stg_bikeshare_station__info` | `has_kiosk` (L200–L201) | `not_null` | `YES` (L12) | **FAIL** (nullable & unverified) |
| `stg_bikeshare_station__info` | `station_geom` (L206–L207) | `not_null` | `YES` (L13) | **FAIL** (nullable & unverified) |

#### Blocking Failure 3: Output Path Contradiction
- `specs/handoff_stg_sf_bikeshare.md` L7 specifies `drafts/schema.yml`, while L1 places `schema.yml` in `models/staging/sf_bikeshare/`. `drafts/schema.yml` does not exist.

#### Non-Blocking Warnings
- Unverified profiling numbers in column descriptions (`schema.yml` L22–L23, L174, L179, L189–L195) with no supporting profiling artifact in the repository.
- `start_date` (L29) and `end_date` (L48) are described as `in PST (TIMESTAMP)`, whereas BigQuery `TIMESTAMP` stores UTC (e.g., `2017-10-15T16:09:21Z` in `logs/dbt.log` L734).

---

### 2. `models/staging/sf_bikeshare/sf_bikeshare_sources.yml` — `PASS`

- **Passed:** Exact filename and path; valid dbt `version: 2` source configuration (`bigquery-public-data.san_francisco_bikeshare`); both tables (`bikeshare_trips`, `bikeshare_station_info`) declared; all 33 columns match `specs/sf_bikeshare_schemas.txt` in name, type, and `REQUIRED` tags; zero unverified tests.
- **Non-Blocking Warnings:**
  - Hardcoded volatile row counts (`1,947,417 rows` at L15, `472 rows` at L70) are unverified against the input spec and prone to staleness.
  - `in PST (TIMESTAMP)` (L22, L28) conflicts with BigQuery `TIMESTAMP` UTC semantics.

---

### 3. `models/staging/sf_bikeshare/stg_bikeshare__trips.sql` — `PASS`

- **Passed:** Exact filename and path; valid `{{ source('sf_bikeshare', 'bikeshare_trips') }}` reference (L31); all 21 columns explicitly listed across `source`, `staged`, and final `SELECT`; `start_station_id` (L42) and `end_station_id` (L45) cast from `INT64` to `STRING`; zero joins; compiled and previewed cleanly (`logs/dbt.log` L743–L744).
- **Non-Blocking Warnings:**
  - `config(materialized = 'view')` (L1–L5) duplicates `dbt_project.yml` (L18–L19).
  - Unrequested `trim()` on string columns (including PK `trip_id` at L38) converts whitespace-only strings to `''` rather than `NULL` (no `nullif(..., '')`), and no-op casts are applied to columns already matching their source types.

---

### 4. `models/staging/sf_bikeshare/stg_bikeshare_station__info.sql` — `PASS`

- **Passed:** Exact filename and path mandated by spec; valid `{{ source('sf_bikeshare', 'bikeshare_station_info') }}` reference (L22); all 12 columns explicitly listed across all CTEs and final `SELECT`; `station_id` kept as `STRING` (L29); zero joins; compiled and previewed cleanly (`logs/dbt.log` L572–L573).
- **Non-Blocking Warnings:** Same minor notes as `stg_bikeshare__trips.sql` (redundant `config(materialized = 'view')`, no-op casts, `trim()` without `nullif(..., '')`).

---

## Spec File Notes (`specs/handoff_stg_sf_bikeshare.md`)

- L3 references `specs/handoff_stg_df_bikeshare.md` (typo for `specs/handoff_stg_sf_bikeshare.md`) and `specs/bikeshare_schemas.txt` (actual filename is `specs/sf_bikeshare_schemas.txt`).
- L1 (`models/staging/sf_bikeshare` -> `schema.yml`) and L7 (`drafts/schema.yml`) contradict each other on the output path for `schema.yml`.
