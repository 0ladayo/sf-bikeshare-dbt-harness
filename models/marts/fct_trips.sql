{{
    config(
        materialized = 'table',
        partition_by = {
            'field': 'start_date',
            'data_type': 'timestamp',
            'granularity': 'month'
        },
        cluster_by = ['start_station_id', 'end_station_id', 'subscription_type']
    )
}}

with trips as (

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
        bike_share_for_all_trip
    from {{ ref('stg_bikeshare__trips') }}

),

stations as (

    select
        station_id,
        region_name
    from {{ ref('dim_stations') }}

),

final as (

    select
        trips.trip_id,
        trips.start_station_id,
        trips.end_station_id,
        trips.bike_number,
        trips.start_date,
        trips.end_date,
        datetime(trips.start_date, 'America/Los_Angeles') as start_datetime_sf,
        trips.duration_sec,
        round(trips.duration_sec / 60.0, 2) as duration_min,
        coalesce(
            nullif(trips.subscriber_type, 'nan'),
            trips.c_subscription_type
        ) as subscription_type,
        trips.member_birth_year,
        case
            when trips.member_birth_year between 1920 and 2015
                then extract(year from trips.start_date at time zone 'UTC') - trips.member_birth_year
        end as rider_age_at_trip,
        trips.member_gender,
        trips.bike_share_for_all_trip,
        trips.zip_code,
        trips.start_station_name,
        trips.end_station_name,
        start_stations.region_name as start_region_name,
        end_stations.region_name as end_region_name,
        trips.start_station_latitude,
        trips.start_station_longitude,
        trips.end_station_latitude,
        trips.end_station_longitude,
        start_stations.station_id is not null as has_known_start_station,
        end_stations.station_id is not null as has_known_end_station,
        trips.start_station_id = trips.end_station_id as is_round_trip,
        trips.end_date < trips.start_date as is_inverted_timestamp,
        trips.duration_sec > 86400 as is_over_24h_trip,
        coalesce(
            trips.member_birth_year < 1920 or trips.member_birth_year > 2015,
            false
        ) as is_implausible_birth_year
    from trips
    left join stations as start_stations
        on trips.start_station_id = start_stations.station_id
    left join stations as end_stations
        on trips.end_station_id = end_stations.station_id

)

select
    trip_id,
    start_station_id,
    end_station_id,
    bike_number,
    start_date,
    end_date,
    start_datetime_sf,
    duration_sec,
    duration_min,
    subscription_type,
    member_birth_year,
    rider_age_at_trip,
    member_gender,
    bike_share_for_all_trip,
    zip_code,
    start_station_name,
    end_station_name,
    start_region_name,
    end_region_name,
    start_station_latitude,
    start_station_longitude,
    end_station_latitude,
    end_station_longitude,
    has_known_start_station,
    has_known_end_station,
    is_round_trip,
    is_inverted_timestamp,
    is_over_24h_trip,
    is_implausible_birth_year
from final
