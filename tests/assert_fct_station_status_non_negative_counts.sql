-- Bike and dock counts should never be negative
select
    station_id,
    num_bikes_available,
    num_docks_available
from {{ ref('fct_station_status') }}
where num_bikes_available < 0
   or num_docks_available < 0
