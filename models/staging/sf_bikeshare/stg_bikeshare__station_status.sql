with source as (

    select
        station_id,
        num_bikes_available,
        num_bikes_disabled,
        num_docks_available,
        num_docks_disabled,
        is_installed,
        is_renting,
        is_returning,
        last_reported,
        num_ebikes_available,
        eightd_has_available_keys
    from {{ source('sf_bikeshare', 'bikeshare_station_status') }}

),

staged as (

    select
        station_id,
        num_bikes_available,
        num_bikes_disabled,
        num_docks_available,
        num_docks_disabled,
        is_installed,
        is_renting,
        is_returning,
        timestamp_seconds(last_reported) as last_reported,
        num_ebikes_available,
        eightd_has_available_keys
    from source

)

select
    station_id,
    num_bikes_available,
    num_bikes_disabled,
    num_docks_available,
    num_docks_disabled,
    is_installed,
    is_renting,
    is_returning,
    last_reported,
    num_ebikes_available,
    eightd_has_available_keys
from staged
