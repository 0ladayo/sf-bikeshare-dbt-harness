# Mart Data Profiling: `sf_bikeshare`

**Profiled Dataset:** `learn-terraform-492418.dbt_sf_bikeshare` (materialized staging views)  
**Date:** 2026-12-09 (updated 2026-12-12)

---

## 1. Row Counts & Time Coverage

### Queries Run

```sql
-- Trips row count & timestamp range
SELECT
    COUNT(*) AS row_count,
    MIN(start_date) AS min_start_date,
    MAX(start_date) AS max_start_date,
    MIN(end_date) AS min_end_date,
    MAX(end_date) AS max_end_date
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`;

-- Regions row count
SELECT COUNT(*) AS row_count
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__regions`;

-- Station info row count
SELECT COUNT(*) AS row_count
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_info`;

-- Station status row count & timestamp range
SELECT
    COUNT(*) AS row_count,
    MIN(last_reported) AS earliest_date,
    MAX(last_reported) AS latest_date
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_status`;
```

### Results

| Model | Row Count | Min Timestamp (UTC) | Max Timestamp (UTC) |
| :--- | ---: | :--- | :--- |
| `stg_bikeshare__trips` | 1,947,417 | `start_date`: `2013-08-29 09:08:00 UTC`<br>`end_date`: `2013-08-29 09:11:00 UTC` | `start_date`: `2018-04-30 23:58:45 UTC`<br>`end_date`: `2018-05-01 18:56:06 UTC` |
| `stg_bikeshare__regions` | 6 | N/A | N/A |
| `stg_bikeshare__station_info` | 472 | N/A | N/A |
| `stg_bikeshare__station_status` | 661 | `last_reported`: `2026-09-21 20:12:15 UTC` | `last_reported`: `2026-12-08 23:59:09 UTC` |

### Notes
- `trips` is historical data from Aug 2013 to May 2018. `station_status` is a recent snapshot from Sep to Dec 2026.
- `station_status` has 661 stations while `station_info` has 472, so at least 189 stations in `station_status` cannot match `station_info`.

---

## 2. Referential Integrity (Orphan Keys)

### Queries Run

```sql
-- Check NULL proportion on trips start_station_id / end_station_id
SELECT
    (100.0 * SUM(CASE WHEN start_station_id IS NULL OR end_station_id IS NULL THEN 1 ELSE 0 END)) / COUNT(*) AS null_proportion
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`;

-- Check station_info station_id overlap with station_status
SELECT COUNT(DISTINCT(station_id)) AS missing_station_id
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_info` i
WHERE NOT EXISTS (
    SELECT 1
    FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_status` s
    WHERE i.station_id = s.station_id
);

-- Check non-null station_info.region_id against regions.region_id
SELECT COUNT(DISTINCT(i.region_id)) AS missing_region_id
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_info` i
WHERE i.region_id IS NOT NULL
  AND NOT EXISTS (
      SELECT 1
      FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__regions` r
      WHERE i.region_id = r.region_id
  );

-- Check unmatched start_station_id in trips vs station_info
SELECT COUNT(*) AS cnt
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips` t
WHERE NOT EXISTS (
    SELECT 1
    FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_info` i
    WHERE t.start_station_id = i.station_id
);

-- Check unmatched end_station_id in trips vs station_info
SELECT COUNT(*) AS cnt
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips` t
WHERE NOT EXISTS (
    SELECT 1
    FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_info` i
    WHERE t.end_station_id = i.station_id
);

-- Check NULL region_id rows in station_info
SELECT COUNT(*) AS cnt
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_info`
WHERE region_id IS NULL;

-- Sample station_id and external_id from station_info
SELECT station_id, external_id, name
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_info`
LIMIT 5;

-- Sample station_id from station_status
SELECT station_id, num_bikes_available, last_reported
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_status`
LIMIT 5;

-- Check non-null external_id count and overlap with station_status
SELECT
    COUNTIF(i.external_id IS NOT NULL) AS non_null_external_ids,
    COUNT(s.station_id) AS matched_on_external_id
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_info` i
LEFT JOIN `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_status` s
    ON i.external_id = s.station_id;
```

### Results

| Relationship Check | Total Rows | Null FK Rows | Unmatched Non-Null Rows | Unmatched % |
| :--- | ---: | ---: | ---: | ---: |
| `trips.start_station_id -> station_info.station_id` | 1,947,417 | 0 (0.0%) | 265,219 | 13.62% |
| `trips.end_station_id -> station_info.station_id` | 1,947,417 | 0 (0.0%) | 274,872 | 14.11% |
| `station_info.station_id -> station_status.station_id` | 472 | 0 | 472 | 100.0% |
| `station_status.station_id -> station_info.station_id` | 661 | 0 | 661 | 100.0% |
| `station_info.region_id -> regions.region_id` | 472 | 9 (1.91%) | 0 | 0.0% |
| `station_info.external_id -> station_status.station_id` | 472 | 472 (100.0%) | 0 | N/A |

### Notes
- `trips` has 265,219 unmatched `start_station_id` rows (13.62%) and 274,872 unmatched `end_station_id` rows (14.11%) against `station_info`.
- `station_info.station_id` uses legacy numeric strings (e.g., `523`, `501`, `504`), while `station_status.station_id` uses UUIDs and 19-digit IDs (e.g., `a0b6621e-016f-4a91-918c-2140bfd9813c`, `2279477252243150202`).
- `station_info.external_id` is NULL in all 472 rows, so there is no key linking `station_info` to `station_status`.
- `station_info` has 9 rows (1.91%) with `region_id IS NULL`; all non-null `region_id` values match `regions.region_id` (0 missing).
- `trips` has no NULLs in `start_station_id` or `end_station_id`.

---

## 3. Trip Anomalies

### Queries Run

```sql
-- Check for missing start_date
SELECT COUNT(*) AS null_count
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`
WHERE start_date IS NULL;

-- Check for missing start_date or end_date via timestamp diff
SELECT COUNT(*) AS null_timestamp
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`
WHERE TIMESTAMP_DIFF(end_date, start_date, SECOND) IS NULL;

-- Trips with 0 or negative duration
SELECT COUNT(*) AS invalid_duration
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`
WHERE TIMESTAMP_DIFF(end_date, start_date, SECOND) <= 0;

-- Trips longer than 24 hours (86,400 seconds)
SELECT COUNT(*) AS outlier_duration
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`
WHERE TIMESTAMP_DIFF(end_date, start_date, SECOND) > 86400;

-- Trips where end_date is before start_date
SELECT COUNT(*) AS outlier_timestamp
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`
WHERE end_date < start_date;

-- Birth years after 2015
SELECT COUNT(*) AS outlier_birth_year
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`
WHERE member_birth_year > 2015;

-- Birth years before 1920
SELECT COUNT(*) AS outlier_birth_year
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`
WHERE member_birth_year < 1920;

-- Check raw duration_sec and missing birth years
SELECT
    COUNTIF(duration_sec IS NULL) AS duration_sec_nulls,
    COUNTIF(duration_sec <= 0) AS duration_sec_le_zero,
    COUNTIF(duration_sec != TIMESTAMP_DIFF(end_date, start_date, SECOND)) AS duration_vs_ts_diff_mismatch,
    COUNTIF(member_birth_year IS NULL) AS birth_year_nulls
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`;
```

### Results

| Anomaly Check | Row Count | % of Trips (1,947,417) |
| :--- | ---: | ---: |
| `start_date IS NULL` | 0 | 0.0000% |
| `TIMESTAMP_DIFF(end_date, start_date, SECOND) IS NULL` | 0 | 0.0000% |
| `TIMESTAMP_DIFF(end_date, start_date, SECOND) <= 0` | 1 | 0.0001% |
| `end_date < start_date` | 1 | 0.0001% |
| `TIMESTAMP_DIFF(end_date, start_date, SECOND) > 86400` (> 24h) | 296 | 0.0152% |
| `duration_sec IS NULL` | 0 | 0.0000% |
| `duration_sec <= 0` | 0 | 0.0000% |
| `duration_sec != TIMESTAMP_DIFF(end_date, start_date, SECOND)` | 1,449,781 | 74.45% |
| `member_birth_year IS NULL` | 1,084,531 | 55.69% |
| `member_birth_year > 2015` | 0 | 0.0000% |
| `member_birth_year < 1920` | 843 | 0.0433% |

### Notes
- `start_date`, `end_date`, and `duration_sec` have zero NULLs, and `duration_sec` is always positive (`0` rows `<= 0`).
- `duration_sec` differs from `TIMESTAMP_DIFF(end_date, start_date, SECOND)` on 1,449,781 rows (74.45%), likely because older trips have minute-rounded timestamps while `duration_sec` stores exact seconds.
- Exactly 1 trip has `end_date < start_date`, and 296 trips (0.0152%) last over 24 hours.
- `member_birth_year` is NULL on 1,084,531 rows (55.69%), has 843 values `< 1920` (0.0433%), and 0 values `> 2015`.

---

## 4. Categorical Values

### Queries Run

```sql
-- Distinct counts
SELECT COUNT(DISTINCT(subscriber_type)) AS unique_subscriber_count
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`;

SELECT COUNT(DISTINCT(c_subscription_type)) AS unique_c_subscription_count
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`;

SELECT COUNT(DISTINCT(member_gender)) AS unique_member_gender_count
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`;

SELECT COUNT(DISTINCT(bike_share_for_all_trip)) AS unique_bikeshare_for_all_trip
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`;

-- Value distributions
SELECT subscriber_type, COUNT(*) AS cnt
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`
GROUP BY subscriber_type;

SELECT c_subscription_type, COUNT(*) AS cnt
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`
GROUP BY c_subscription_type;

SELECT member_gender, COUNT(*) AS cnt
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`
GROUP BY member_gender;

SELECT bike_share_for_all_trip, COUNT(*) AS cnt
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`
GROUP BY bike_share_for_all_trip;

-- All regions
SELECT region_id, name
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__regions`;

-- Cross-tab subscriber_type vs c_subscription_type
SELECT subscriber_type, c_subscription_type, COUNT(*) AS cnt
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__trips`
GROUP BY subscriber_type, c_subscription_type;
```

### Results

**`subscriber_type`** (3 distinct non-null values)

| Value | Row Count | % of Trips |
| :--- | ---: | ---: |
| `nan` (literal string) | 983,646 | 50.51% |
| `Subscriber` | 788,609 | 40.49% |
| `Customer` | 175,162 | 8.99% |

**`c_subscription_type`** (2 distinct non-null values)

| Value | Row Count | % of Trips |
| :--- | ---: | ---: |
| `NULL` | 963,771 | 49.49% |
| `Subscriber` | 846,837 | 43.49% |
| `Customer` | 136,809 | 7.03% |

**`member_gender`** (3 distinct non-null values)

| Value | Row Count | % of Trips |
| :--- | ---: | ---: |
| `NULL` | 1,084,304 | 55.68% |
| `Male` | 651,771 | 33.47% |
| `Female` | 199,202 | 10.23% |
| `Other` | 12,140 | 0.62% |

**`bike_share_for_all_trip`** (2 distinct non-null values)

| Value | Row Count | % of Trips |
| :--- | ---: | ---: |
| `NULL` | 1,503,346 | 77.20% |
| `No` | 404,279 | 20.76% |
| `Yes` | 39,792 | 2.04% |

**`subscriber_type` vs `c_subscription_type` cross-tab**

| `subscriber_type` | `c_subscription_type` | Row Count |
| :--- | :--- | ---: |
| `nan` | `Customer` | 136,809 |
| `nan` | `Subscriber` | 846,837 |
| `Subscriber` | `NULL` | 788,609 |
| `Customer` | `NULL` | 175,162 |

**`stg_bikeshare__regions`** (all 6 rows)

| `region_id` | `name` |
| ---: | :--- |
| 3 | San Francisco |
| 5 | San Jose |
| 12 | Oakland |
| 13 | Emeryville |
| 14 | Berkeley |
| 23 | 8D |

### Notes
- `subscriber_type` and `c_subscription_type` never overlap: whenever `subscriber_type = 'nan'` (983,646 rows), `c_subscription_type` is populated, and whenever `subscriber_type` is `Subscriber` or `Customer` (963,771 rows), `c_subscription_type` is `NULL`.
- `member_gender` (`Male`, `Female`, `Other`) and `bike_share_for_all_trip` (`Yes`, `No`) have clean categories and fit `accepted_values` tests (ignoring NULLs).

---

## 5. Station Status & Station Info Sanity

### Queries Run

```sql
-- Check negative bikes available
SELECT COUNT(*) AS anomaly_bikes_available
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_status`
WHERE num_bikes_available < 0;

-- Check negative docks available
SELECT COUNT(*) AS anomaly_docks_available
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_status`
WHERE num_docks_available < 0;

-- Check zero capacity in station_info
SELECT COUNT(*) AS inactive_station
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_info`
WHERE capacity = 0;

-- Check NULL capacity in station_info
SELECT COUNT(*) AS missing_capacity
FROM `learn-terraform-492418.dbt_sf_bikeshare.stg_bikeshare__station_info`
WHERE capacity IS NULL;
```

### Results

| Sanity Check | Table | Row Count |
| :--- | :--- | ---: |
| `num_bikes_available < 0` | `stg_bikeshare__station_status` | 0 |
| `num_docks_available < 0` | `stg_bikeshare__station_status` | 0 |
| `capacity = 0` | `stg_bikeshare__station_info` | 13 |
| `capacity IS NULL` | `stg_bikeshare__station_info` | 0 |

### Notes
- `station_status` has no negative bike or dock counts.
- `station_info.capacity` has no NULLs, but 13 stations have `capacity = 0`, so any division by `capacity` needs `SAFE_DIVIDE`.

---

## 6. Mart Design Decisions

- **Models & Grain:**
  - `models/marts/dim_stations.sql`: 1 row per `station_id` (472 rows). Left joins `stg_bikeshare__station_info` to `stg_bikeshare__regions` on `region_id`, drops `external_id` (100% NULL), and adds `has_region` and `is_zero_capacity` flags.
  - `models/marts/fct_trips.sql`: 1 row per `trip_id` (1,947,417 rows). Left joins `stg_bikeshare__trips` to `dim_stations` for start and end stations. Keeps trip measures (`duration_sec`, `duration_min`) and rider fields on the fact table since there is no unique rider ID for a separate member dimension.
  - `models/marts/fct_station_status.sql`: 1 row per `station_id` (661 rows). Kept as a standalone snapshot table because its station IDs do not match `station_info` or `trips` and `external_id` is always NULL.
- **Orphan Stations:** Keep all 1,947,417 trips using `LEFT JOIN` so historical records are not lost, and flag matched rows with `has_known_start_station` and `has_known_end_station`.
- **Anomalies & Cleanup (Keep and Flag):**
  - Combine `subscriber_type` (`'nan'`) and `c_subscription_type` into one `subscription_type` column using `coalesce(nullif(subscriber_type, 'nan'), c_subscription_type)`.
  - Use `duration_sec` as the main duration field (no NULLs and no values `<= 0`) and add `duration_min`.
  - Keep every trip row and flag issues with `is_inverted_timestamp` (`end_date < start_date`), `is_over_24h_trip` (`duration_sec > 86400`), and `is_implausible_birth_year` (`< 1920` or `> 2015`). Only calculate `rider_age_at_trip` for birth years between 1920 and 2015.
  - Keep UTC `start_date` and `end_date`, and add `start_datetime_sf` (`America/Los_Angeles`) for local SF time analysis.
- **Partitioning, Clustering & Contracts:** Partition `fct_trips` by month on `start_date`, cluster by `start_station_id`, `end_station_id`, and `subscription_type`, and enforce dbt model contracts on all three marts.
- **Tests:**
  - Generic tests: `unique` and `not_null` on primary keys, `not_null` on verified non-null fields and flags, `accepted_values` on `subscription_type`, `member_gender`, `bike_share_for_all_trip`, and `region_name`, and `relationships` from `fct_trips` to `dim_stations` on rows where the station is known.
  - Singular tests in `tests/`: row-count checks for `dim_stations` and `fct_trips` against staging (no fan-out or dropped rows), `duration_sec > 0`, and non-negative bike/dock counts in `fct_station_status`.
