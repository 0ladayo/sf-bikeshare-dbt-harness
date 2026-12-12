# SF Bikeshare Analytics Pipeline

A dbt (`2.0.13`) and BigQuery project built on the public `bigquery-public-data.san_francisco_bikeshare` dataset.

The goal of this project is twofold: build a clean dimensional model in BigQuery, and test how to use AI coding agents safely in an analytics workflow. Rather than blindly accepting generated SQL, every model is backed by exported schemas, a short rules file ([`AGENTS.md`](AGENTS.md)), manual data profiling in BigQuery, and strict verification (`dbt compile --static-analysis strict`, model contracts, and dbt tests).

---

## Architecture & Lineage

```mermaid
flowchart TD
    subgraph SRC["BigQuery Public Sources (san_francisco_bikeshare)"]
        S_TRIPS[("bikeshare_trips (1.95M rows, 2013-2018)")]
        S_INFO[("bikeshare_station_info (472 rows)")]
        S_REG[("bikeshare_regions (6 rows)")]
        S_STAT[("bikeshare_station_status (661 rows, 2026)")]
    end

    subgraph STG["Staging Layer (BigQuery Views | 18 Tests)"]
        STG_TRIPS["stg_bikeshare__trips (cast station IDs, clean strings)"]
        STG_INFO["stg_bikeshare__station_info (explicit cols, clean strings)"]
        STG_REG["stg_bikeshare__regions (clean region names)"]
        STG_STAT["stg_bikeshare__station_status (epoch to UTC TIMESTAMP)"]
    end

    subgraph MARTS["Marts Layer (Contracted BigQuery Tables | 45 Tests)"]
        DIM_ST["dim_stations (1 row per station_id)"]
        FCT_TRIPS["fct_trips (monthly partitioned + clustered)"]
        FCT_STAT["fct_station_status (standalone live snapshot)"]
    end

    subgraph GATE["Verification & Audits"]
        SPEC["specs/ + AGENTS.md"]
        VERIFY["dbt compile --static-analysis strict + dbt build (70/70)"]
        AUDIT["audit/ (independent log reviews)"]
        SPEC --> VERIFY --> AUDIT
    end

    S_TRIPS --> STG_TRIPS
    S_INFO --> STG_INFO
    S_REG --> STG_REG
    S_STAT --> STG_STAT

    STG_INFO --> DIM_ST
    STG_REG --> DIM_ST
    STG_TRIPS --> FCT_TRIPS
    DIM_ST --> FCT_TRIPS
    STG_STAT --> FCT_STAT
```

Build status: `7 models | 63 tests | 70/70 passing` (0 errors, 0 warnings).

---

## What Profiling Showed (and How It Shaped the Marts)

Before writing any mart SQL, I ran profiling queries against the four staging views in BigQuery. All queries and results are saved in [`specs/profiling_marts.md`](specs/profiling_marts.md). A few things stood out right away:

- **`station_info` and `station_status` cannot be joined.**
  Checking key overlap showed 0 matching rows between `station_info.station_id` and `station_status.station_id`. `station_info` uses old short numeric IDs (like `523`), while `station_status` has 2026 UUIDs and 19-digit IDs. I also checked `station_info.external_id`, and it is NULL in all 472 rows. Because there is no valid join key to `station_info` or `trips`, `fct_station_status` is kept as a standalone snapshot table and `external_id` is dropped from `dim_stations`.

- **`subscriber_type` and `c_subscription_type` are split cleanly in half.**
  `subscriber_type` has the literal text `'nan'` on 983,646 rows (50.51%). A cross-tab showed that `c_subscription_type` is filled in on those exact 983,646 rows and NULL everywhere else. In `fct_trips`, I combined them into one `subscription_type` column with `coalesce(nullif(subscriber_type, 'nan'), c_subscription_type)`.

- **About 14% of historical trips point to stations missing from `station_info`.**
  265,219 trips (13.62%) have an unmatched `start_station_id` and 274,872 (14.11%) have an unmatched `end_station_id`. Dropping those rows would erase historical trips, so `fct_trips` keeps all 1,947,417 rows using a `LEFT JOIN` to `dim_stations` and adds `has_known_start_station` and `has_known_end_station` flags. The dbt `relationships` tests on `fct_trips` run only on rows where those flags are true.

- **No unique rider ID means no `dim_members` table.**
  `trips` has rider fields (`member_birth_year`, `member_gender`, `bike_share_for_all_trip`), but nothing that identifies a person across trips. Those fields stay on `fct_trips`.

- **Keep weird rows and flag them instead of silently dropping them.**
  `duration_sec` has 0 NULLs and 0 values `<= 0`, whereas `TIMESTAMP_DIFF(end_date, start_date, SECOND)` disagrees with it on 74.45% of rows (likely because older timestamps were rounded to the minute). I also found 1 trip with `end_date < start_date`, 296 trips over 24 hours, 843 birth years before 1920, and 13 stations with `capacity = 0`. So `fct_trips` uses `duration_sec` as the main duration column, keeps every row, flags those edge cases (`is_inverted_timestamp`, `is_over_24h_trip`, `is_implausible_birth_year`), and only computes `rider_age_at_trip` for birth years between 1920 and 2015. All ratios in `fct_station_status` use `safe_divide`.

---

## Partitioning, Clustering, and Tests

`fct_trips` is partitioned by month on `start_date` (UTC) and clustered by `start_station_id`, `end_station_id`, and `subscription_type`.

Running a one-month query (`April 2018`) in BigQuery dry-run:

| Table / View | Bytes Processed | Difference |
| :--- | ---: | ---: |
| `stg_bikeshare__trips` (unpartitioned view) | 368.60 MB | - |
| `fct_trips` (monthly partitioned + clustered table) | 29.41 MB | **92% less** |

All three mart models enforce dbt model contracts (`contract: { enforced: true }`). The [`tests/`](tests/) folder also has singular tests that check row counts against staging (to catch join fan-out or dropped rows), positive `duration_sec`, and non-negative bike/dock counts.

---

## Testing the AI Agent Harness (Round 1 vs. Round 2)

I built the staging layer in two passes to see if writing down real failure modes in [`AGENTS.md`](AGENTS.md) actually improved agent output:

| | Round 1 (Spec Only, No `AGENTS.md`) | Round 2 (With `AGENTS.md` + Schema Export) |
| :--- | :--- | :--- |
| Audit log | [`audit/audit_stg_sf_bikeshare.md`](audit/audit_stg_sf_bikeshare.md) | [`audit/audit_stg_sf_bikeshare_2.md`](audit/audit_stg_sf_bikeshare_2.md) |
| Result | **FAIL** | **PASS** |
| Blocking issues | **3** (`0/20` tests run, 13 `not_null` on nullable columns, wrong path) | **0** |
| Warnings | **4** (no-op casts, redundant `config`, hardcoded row counts, PST instead of UTC) | **0** |
| Tests run in BigQuery | `0 / 20` (fixed to `7 / 7` in [`remediation`](audit/remediation_stg_sf_bikeshare.md)) | **`11 / 11` on first pass** |

---

## Project Layout

```text
├── AGENTS.md                       # Rules, boundaries, and verification commands
├── dbt_project.yml                 # Staging views and mart table defaults
├── packages.yml                    # dbt packages (codegen, dbt_utils)
├── package-lock.yml                # Locked package versions
├── profiles.example.yml            # Sample BigQuery profile
├── models/
│   ├── staging/sf_bikeshare/       # 4 staging views, source config, 18 tests
│   └── marts/                      # dim_stations, fct_trips, fct_station_status + contracts
├── tests/                          # Singular row-count and sanity tests
├── specs/                          # Schema exports, task specs, and profiling notes
└── audit/                          # Round 1/2 audits and remediation notes
```

---

## Running Locally

1. Copy [`profiles.example.yml`](profiles.example.yml) to `~/.dbt/profiles.yml` and add your GCP project ID and BigQuery dataset.
2. Log in with `gcloud auth application-default login`.
3. Install packages, check static analysis, and build the project:

```bash
dbt deps
dbt compile --static-analysis strict
dbt build
```

---

## What's Next

- **V1 (Done):** BigQuery + dbt 2.0 pipeline, audited staging harness, BigQuery profiling notes, and contracted/partitioned marts.
- **V2.1:** Add a read-only `dbt-mcp` setup and turn the staging and audit steps into reusable `SKILL.md` files.
- **V2.2:** Build a small Python profiling agent with `sqlglot` SELECT-only checks, a 1 GB BigQuery dry-run limit, and a red-team eval suite.
- **Later:** Add a semantic layer, deploy on Cloud Run with Terraform and OpenTelemetry logging, and add a Write-Audit-Publish ingestion pipeline.
