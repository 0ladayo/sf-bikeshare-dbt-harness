with source as (

    select
        station_id,
        name,
        short_name,
        lat,
        lon,
        region_id,
        rental_methods,
        capacity,
        external_id,
        eightd_has_key_dispenser,
        has_kiosk,
        station_geom
    from {{ source('sf_bikeshare', 'bikeshare_station_info') }}

),

staged as (

    select
        station_id,
        nullif(trim(name), '') as name,
        nullif(trim(short_name), '') as short_name,
        lat,
        lon,
        region_id,
        nullif(trim(rental_methods), '') as rental_methods,
        capacity,
        nullif(trim(external_id), '') as external_id,
        eightd_has_key_dispenser,
        has_kiosk,
        station_geom
    from source

)

select
    station_id,
    name,
    short_name,
    lat,
    lon,
    region_id,
    rental_methods,
    capacity,
    external_id,
    eightd_has_key_dispenser,
    has_kiosk,
    station_geom
from staged
