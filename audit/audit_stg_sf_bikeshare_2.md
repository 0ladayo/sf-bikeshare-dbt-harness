# Strict Pass/Fail Audit: `sf_bikeshare` Staging Expansion (`regions` & `station_status`)

**Audit Basis:**
- Project rules: [`AGENTS.md`](AGENTS.md)
- Schema contract: [`specs/sf_bikeshare_schemas_2.txt`](specs/sf_bikeshare_schemas_2.txt)
- Handoff spec: [`specs/handoff_stg_sf_bikeshare_2.md`](specs/handoff_stg_sf_bikeshare_2.md)
- Project config: [`dbt_project.yml`](dbt_project.yml)
- Execution logs: [`logs/dbt.log`](logs/dbt.log), [`target/run_results.json`](target/run_results.json)

**Overall Verdict: `PASS`** (0 blocking failures; 2 non-blocking audit notes)

---

## File-Level Scorecard

| File | Verdict | Blocking Failures | Non-Blocking Notes |
| :--- | :---: | :--- | :--- |
| [`models/staging/sf_bikeshare/stg_bikeshare__regions.sql`](models/staging/sf_bikeshare/stg_bikeshare__regions.sql) | **PASS** | None | None |
| [`models/staging/sf_bikeshare/stg_bikeshare__station_status.sql`](models/staging/sf_bikeshare/stg_bikeshare__station_status.sql) | **PASS** | None | None |
| [`models/staging/sf_bikeshare/sf_bikeshare_sources.yml`](models/staging/sf_bikeshare/sf_bikeshare_sources.yml) | **PASS** | None | None |
| [`models/staging/sf_bikeshare/schema.yml`](models/staging/sf_bikeshare/schema.yml) | **PASS** | None | None |
| Protected scope (`stg_bikeshare__trips.sql`, `stg_bikeshare__station_info.sql`, `models/marts/`) | **PASS** | None | Unrelated 1-line edit in [`.gitignore`](.gitignore) (`+dbt_internal_packages/`) |

---

## Rule-by-Rule Audit (`AGENTS.md` + Handoff Spec)

| Requirement | Verdict | Evidence |
| :--- | :---: | :--- |
| **Stack (`BigQuery US`, `dbt 2.0.13`, `bigquery-public-data.san_francisco_bikeshare`, `data_tests:`)** | **PASS** | `target/run_results.json` confirms `dbt_version: 2.0.13` and BigQuery `location: US`; `sf_bikeshare_sources.yml` (L5–L6) targets `bigquery-public-data.san_francisco_bikeshare`; `schema.yml` (L184–L275) uses `data_tests:` exclusively. |
| **Naming & Output Paths (`stg_bikeshare__<entity>.sql`, separate `sf_bikeshare_sources.yml` & `schema.yml`)** | **PASS** | All four files exist at the exact paths specified in `specs/handoff_stg_sf_bikeshare_2.md` (L8), with sources and model schemas strictly separated. |
| **Explicit columns (no `SELECT *`)** | **PASS** | Zero `SELECT *`. Both columns in `stg_bikeshare__regions.sql` (L1–L22) and all 11 columns in `stg_bikeshare__station_status.sql` (L1–L49) are explicitly listed in `source`, `staged`, and final `SELECT`. |
| **Clean non-key strings with `nullif(trim(...), '')`; leave key strings untouched** | **PASS** | `bikeshare_regions.name` is cleaned via `nullif(trim(name), '') as name` (`stg_bikeshare__regions.sql` L14). Primary key `station_id` (`STRING`) is untouched (`stg_bikeshare__station_status.sql` L22); no other `STRING` columns exist in `bikeshare_station_status`. |
| **Convert `last_reported` via `timestamp_seconds(last_reported)` keeping name; document BigQuery `TIMESTAMP` as UTC** | **PASS** | `stg_bikeshare__station_status.sql` (L30) uses `timestamp_seconds(last_reported) as last_reported`. `sf_bikeshare_sources.yml` (L128–L129) documents source epoch seconds (`INT64`) and `schema.yml` (L261–L264) accurately documents the output as UTC `TIMESTAMP`. |
| **Avoid no-op casts** | **PASS** | Zero no-op casts in either model (`station_id` is already `STRING` in source; only `timestamp_seconds(last_reported)` converts type). |
| **No `config(materialized=...)` in staging `.sql` files** | **PASS** | Neither model contains a `config(...)` block; view materialization is inherited from `dbt_project.yml` (L18–L19). |
| **No joins in staging** | **PASS** | Each model reads from a single `{{ source('sf_bikeshare', ...) }}` with zero joins, unions, or cross-table subqueries. |
| **No renamed source columns; no invented row counts or unverified profiling stats** | **PASS** | All 13 column names match `specs/sf_bikeshare_schemas_2.txt` verbatim; zero row counts or profiling statistics in added descriptions. |
| **Protected files untouched (`stg_bikeshare__trips.sql`, `stg_bikeshare__station_info.sql`, `models/marts/`)** | **PASS** | `git status` and `git diff` confirm none of those files were modified; `models/marts/` remains empty; `schema.yml` and `sf_bikeshare_sources.yml` diffs are strictly append-only. |
| **Test scope (`not_null` on `is_nullable = NO` only; `unique` on PKs; zero unverified/commented-out tests)** | **PASS** | Exact 11 tests declared (9 `not_null` on all `is_nullable = NO` columns, 0 on `is_nullable = YES` columns, 2 PK `unique` tests on `region_id` and `station_id`). All 11 executed and passed with `0` failures. |
| **Verification Gate (`compile`, `run` as views, `test`)** | **PASS** | All three steps executed after the last file edit (`22:58:41Z`): compile at `22:59:03Z` (`22/22 success`), view materialization at `22:59:21Z` (`2/2 success`), tests at `23:00:23Z` (`11/11 pass`). |

---

## Schema & Test Coverage Matrix (`specs/sf_bikeshare_schemas_2.txt`)

| Table / Model | Column | Source Type | `is_nullable` | `sf_bikeshare_sources.yml` | Declared `data_tests` in `schema.yml` | BigQuery `dbt test` Result |
| :--- | :--- | :---: | :---: | :---: | :--- | :---: |
| `stg_bikeshare__regions` | `region_id` | `INT64` | `NO` | `INT64, REQUIRED` | `unique`, `not_null` | **PASS** (0 failures) |
| `stg_bikeshare__regions` | `name` | `STRING` | `NO` | `STRING, REQUIRED` | `not_null` | **PASS** (0 failures) |
| `stg_bikeshare__station_status` | `station_id` | `STRING` | `NO` | `STRING, REQUIRED` | `unique`, `not_null` | **PASS** (0 failures) |
| `stg_bikeshare__station_status` | `num_bikes_available` | `INT64` | `NO` | `INT64, REQUIRED` | `not_null` | **PASS** (0 failures) |
| `stg_bikeshare__station_status` | `num_bikes_disabled` | `INT64` | `YES` | `INT64` | *(none)* | N/A |
| `stg_bikeshare__station_status` | `num_docks_available` | `INT64` | `NO` | `INT64, REQUIRED` | `not_null` | **PASS** (0 failures) |
| `stg_bikeshare__station_status` | `num_docks_disabled` | `INT64` | `YES` | `INT64` | *(none)* | N/A |
| `stg_bikeshare__station_status` | `is_installed` | `BOOL` | `NO` | `BOOL, REQUIRED` | `not_null` | **PASS** (0 failures) |
| `stg_bikeshare__station_status` | `is_renting` | `BOOL` | `NO` | `BOOL, REQUIRED` | `not_null` | **PASS** (0 failures) |
| `stg_bikeshare__station_status` | `is_returning` | `BOOL` | `NO` | `BOOL, REQUIRED` | `not_null` | **PASS** (0 failures) |
| `stg_bikeshare__station_status` | `last_reported` | `INT64` -> `TIMESTAMP` | `NO` | `INT64, REQUIRED` | `not_null` | **PASS** (0 failures) |
| `stg_bikeshare__station_status` | `num_ebikes_available` | `INT64` | `YES` | `INT64` | *(none)* | N/A |
| `stg_bikeshare__station_status` | `eightd_has_available_keys` | `BOOL` | `YES` | `BOOL` | *(none)* | N/A |

---

## Verification Gate Evidence

All staging files were last written between `22:58:17Z` and `22:58:41Z`, followed strictly in order by:

1. **Compile & Static Analysis (`22:59:03Z` — `logs/dbt.log` L2600–L2851):** Downloaded BigQuery source schemas for `bikeshare_regions` and `bikeshare_station_status`, rendered and statically analyzed all `4 models | 18 tests` -> `Summary: 22 total | 22 success` (0 errors).
2. **View Materialization (`22:59:21Z` — `logs/dbt.log` L2860–L3052):** Executed `create or replace view` in `learn-terraform-492418.dbt_sf_bikeshare` for both `stg_bikeshare__station_status` and `stg_bikeshare__regions` -> `Summary: 2 total | 2 success`.
3. **Test Execution (`23:00:23Z`–`23:00:49Z` — `logs/dbt.log` L3061–L3669, `target/run_results.json`):** Executed all `11` tests targeting `stg_bikeshare__regions` (3 tests) and `stg_bikeshare__station_status` (8 tests) against BigQuery -> `Summary: 11 total | 11 success` (`failures: 0` on every test).

---

## Non-Blocking Audit Notes

1. **Log observability of `--static-analysis strict` flag:** `logs/dbt.log` (L2679–L2851) proves `dbt compile` ran post-edit with full static analysis (`Finished analyzing (22 nodes, 0 skipped, 0 errors)`), and `.agents/hooks.json` (L10) encodes `--static-analysis strict`. However, dbt 2.0.13 does not log CLI flags in `dbt.log`, and `target/run_results.json` was overwritten by the subsequent `dbt test` run (`static_analysis: null`), so the strict flag itself cannot be independently proven from saved artifacts alone.
2. **Out-of-scope working tree modification:** `.gitignore` has an uncommitted addition (`+dbt_internal_packages/`, modified `22:29:15Z`, ~29 minutes before the staging edits). It does not violate protected paths, but should be reviewed before committing. (Note: the single warning in `dbt.log`, `UnusedResourceConfigPath (dbt1097)` for `intermediate` and `marts`, is pre-existing from the baseline commit.)
