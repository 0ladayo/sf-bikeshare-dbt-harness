-- Make sure fct_trips keeps every row from stg_bikeshare__trips (no fan-out or dropped trips)
with staging_count as (

    select count(*) as cnt
    from {{ ref('stg_bikeshare__trips') }}

),

mart_count as (

    select count(*) as cnt
    from {{ ref('fct_trips') }}

)

select
    staging_count.cnt as staging_row_count,
    mart_count.cnt as mart_row_count
from staging_count
cross join mart_count
where staging_count.cnt != mart_count.cnt
