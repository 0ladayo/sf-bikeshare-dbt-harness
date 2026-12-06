with source as (

    select
        region_id,
        name
    from {{ source('sf_bikeshare', 'bikeshare_regions') }}

),

staged as (

    select
        region_id,
        nullif(trim(name), '') as name
    from source

)

select
    region_id,
    name
from staged
