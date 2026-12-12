{{
    config(
        materialized = 'table'
    )
}}

with station_status as (

    select
        station_id,
        num_bikes_available,
        num_bikes_disabled,
        num_docks_available,
        num_docks_disabled,
        num_ebikes_available,
        is_installed,
        is_renting,
        is_returning,
        eightd_has_available_keys,
        last_reported
    from {{ ref('stg_bikeshare__station_status') }}

),

final as (

    select
        station_id,
        last_reported,
        num_bikes_available,
        num_bikes_disabled,
        num_docks_available,
        num_docks_disabled,
        num_ebikes_available,
        num_bikes_available + num_docks_available as total_operational_docks,
        num_bikes_available
            + coalesce(num_bikes_disabled, 0)
            + num_docks_available
            + coalesce(num_docks_disabled, 0) as total_reported_docks,
        round(
            safe_divide(num_bikes_available, num_bikes_available + num_docks_available),
            4
        ) as bike_availability_rate,
        round(
            safe_divide(num_ebikes_available, num_bikes_available),
            4
        ) as ebike_share_of_available,
        is_installed,
        is_renting,
        is_returning,
        is_installed and is_renting and is_returning as is_active_station,
        eightd_has_available_keys
    from station_status

)

select
    station_id,
    last_reported,
    num_bikes_available,
    num_bikes_disabled,
    num_docks_available,
    num_docks_disabled,
    num_ebikes_available,
    total_operational_docks,
    total_reported_docks,
    bike_availability_rate,
    ebike_share_of_available,
    is_installed,
    is_renting,
    is_returning,
    is_active_station,
    eightd_has_available_keys
from final
