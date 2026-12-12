-- Make sure dim_stations keeps the exact same row count as stg_bikeshare__station_info (no join fan-out)
with staging_count as (

    select count(*) as cnt
    from {{ ref('stg_bikeshare__station_info') }}

),

mart_count as (

    select count(*) as cnt
    from {{ ref('dim_stations') }}

)

select
    staging_count.cnt as staging_row_count,
    mart_count.cnt as mart_row_count
from staging_count
cross join mart_count
where staging_count.cnt != mart_count.cnt
