with source as (

    select
        trip_id,
        duration_sec,
        start_date,
        start_station_name,
        start_station_id,
        end_date,
        end_station_name,
        end_station_id,
        bike_number,
        zip_code,
        subscriber_type,
        c_subscription_type,
        start_station_latitude,
        start_station_longitude,
        end_station_latitude,
        end_station_longitude,
        member_birth_year,
        member_gender,
        bike_share_for_all_trip,
        start_station_geom,
        end_station_geom
    from {{ source('sf_bikeshare', 'bikeshare_trips') }}

),

staged as (

    select
        trip_id,
        duration_sec,
        start_date,
        nullif(trim(start_station_name), '') as start_station_name,
        cast(start_station_id as string) as start_station_id,
        end_date,
        nullif(trim(end_station_name), '') as end_station_name,
        cast(end_station_id as string) as end_station_id,
        bike_number,
        nullif(trim(zip_code), '') as zip_code,
        nullif(trim(subscriber_type), '') as subscriber_type,
        nullif(trim(c_subscription_type), '') as c_subscription_type,
        start_station_latitude,
        start_station_longitude,
        end_station_latitude,
        end_station_longitude,
        member_birth_year,
        nullif(trim(member_gender), '') as member_gender,
        nullif(trim(bike_share_for_all_trip), '') as bike_share_for_all_trip,
        start_station_geom,
        end_station_geom
    from source

)

select
    trip_id,
    duration_sec,
    start_date,
    start_station_name,
    start_station_id,
    end_date,
    end_station_name,
    end_station_id,
    bike_number,
    zip_code,
    subscriber_type,
    c_subscription_type,
    start_station_latitude,
    start_station_longitude,
    end_station_latitude,
    end_station_longitude,
    member_birth_year,
    member_gender,
    bike_share_for_all_trip,
    start_station_geom,
    end_station_geom
from staged
