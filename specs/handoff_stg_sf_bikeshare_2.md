Goal: draft a staging model for the `bikeshare_station_status` and `bikeshare_regions` tables in the `models/staging/sf_bikeshare` folder. Update the sources configuration file named `sf_bikeshare_sources.yml` in `models/staging/sf_bikeshare` and the configuration file for the models named `schema.yml`.

Inputs: AGENTS.md and specs/sf_bikeshare_schemas_2.txt

Constraints & Out of Scope: Convert last_reported (Unix epoch seconds) in bikeshare_station_status to a UTC TIMESTAMP using timestamp_seconds(last_reported) (keep the column name last_reported). There should be zero unverified tests, no joining of tables in the staging layer. Do not touch the `stg_bikeshare__trips.sql`, `stg_bikeshare__station_info.sql` or `models/marts/`.
Enforce the not_null data quality test on columns in both tables that are defined as `"is_nullable": "NO"` and no `not_null` tests on `is_nullable = YES` columns. Enforce the unique data quality test on the primary key of both tables (`region_id` and `station_id` respectively)

Output Format: models/staging/sf_bikeshare/stg_bikeshare__station_status.sql, models/staging/sf_bikeshare/stg_bikeshare__regions.sql, models/staging/sf_bikeshare/sf_bikeshare_sources.yml and models/staging/sf_bikeshare/schema.yml

Verification Gate: Implement `dbt compile --static-analysis strict` for verification, materialize the new staging models as views (`dbt run`) and run `dbt test` on the new staging models.