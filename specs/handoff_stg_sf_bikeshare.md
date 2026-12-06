Goal: draft a staging model for the `bikeshare_trips` and `bikeshare_station_info` tables in the `models/staging/sf_bikeshare` folder. Create the configuration file for the sources named `sf_bikeshare_sources.yml` in `models/staging/sf_bikeshare` and configuration for the models named `schema.yml` with generic tests such as `unique`, `not_null`.

Inputs: specs/handoff_stg_sf_bikeshare.md and specs/sf_bikeshare_schemas.txt

Constraints: explicit column names, cast station_id in `bikeshare_trips` to STRING, zero unverified tests, no joining of tables in the staging layer

Output Format: models/staging/sf_bikeshare/stg_bikeshare__trips.sql, models/staging/sf_bikeshare/stg_bikeshare__station_info.sql, and models/staging/sf_bikeshare/schema.yml (with column descriptions and generic dbt tests)
