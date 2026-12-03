{{ config(materialized='table') }}

-- Shared location dimension for 311 requests and collisions.
-- Grain: one row per distinct borough and ZIP combination.

WITH stg_311 AS (
    SELECT borough, zip
    FROM {{ ref('stg_nyc_311_dot') }}
),

stg_second AS (
    SELECT borough, zip
    FROM {{ ref('stg_motor_vehicle_collisions_2025') }}
),

stg_311_fact AS (
    SELECT borough, incident_zip AS zip
    FROM {{ ref('stg_service_requests_dot') }}
),

all_locations AS (
    SELECT borough, zip
    FROM stg_311
    WHERE borough IS NOT NULL OR zip IS NOT NULL

    UNION DISTINCT

    SELECT borough, zip
    FROM stg_second
    WHERE borough IS NOT NULL OR zip IS NOT NULL

    UNION DISTINCT

    SELECT borough, zip
    FROM stg_311_fact
    WHERE borough IS NOT NULL OR zip IS NOT NULL
),

location_dimension AS (
    SELECT
        {{ dbt_utils.generate_surrogate_key(['borough', 'zip']) }} AS location_key,
        borough,
        zip,
        zip AS zip_code
    FROM all_locations
),

null_placeholder AS (
    SELECT
        '-1' AS location_key,
        CAST(NULL AS STRING) AS borough,
        CAST(NULL AS STRING) AS zip,
        CAST(NULL AS STRING) AS zip_code
)

SELECT * FROM location_dimension
UNION ALL
SELECT * FROM null_placeholder