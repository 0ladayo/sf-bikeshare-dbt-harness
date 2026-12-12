-- All trips should have a positive duration_sec
select
    trip_id,
    duration_sec
from {{ ref('fct_trips') }}
where duration_sec <= 0
