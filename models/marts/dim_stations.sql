{{
    config(
        materialized = 'table'
    )
}}

with station_info as (

    select
        station_id,
        name,
        short_name,
        lat,
        lon,
        region_id,
        rental_methods,
        capacity,
        eightd_has_key_dispenser,
        has_kiosk,
        station_geom
    from {{ ref('stg_bikeshare__station_info') }}

),

regions as (

    select
        region_id,
        name
    from {{ ref('stg_bikeshare__regions') }}

),

final as (

    select
        station_info.station_id,
        station_info.name as station_name,
        station_info.short_name,
        station_info.lat,
        station_info.lon,
        station_info.region_id,
        regions.name as region_name,
        station_info.rental_methods,
        station_info.capacity,
        station_info.eightd_has_key_dispenser,
        station_info.has_kiosk,
        station_info.station_geom,
        regions.region_id is not null as has_region,
        station_info.capacity = 0 as is_zero_capacity
    from station_info
    left join regions
        on station_info.region_id = regions.region_id

)

select
    station_id,
    station_name,
    short_name,
    lat,
    lon,
    region_id,
    region_name,
    rental_methods,
    capacity,
    eightd_has_key_dispenser,
    has_kiosk,
    station_geom,
    has_region,
    is_zero_capacity
from final
