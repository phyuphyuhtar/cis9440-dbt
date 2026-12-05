{{ config(materialized='table', schema='nyc_homework_warehouse_marts') }}

WITH problems AS (
    SELECT DISTINCT
        COALESCE(NULLIF(TRIM(complaint_type), ''), 'UNKNOWN') AS problem_type,
        COALESCE(NULLIF(TRIM(descriptor), ''), 'UNKNOWN') AS problem_detail
    FROM {{ ref('stg_nyc_311_dot') }}
)

SELECT
    TO_HEX(SHA256(TO_JSON_STRING(
        STRUCT(problem_type, problem_detail)
    ))) AS problem_key,
    problem_type,
    problem_detail,
    REGEXP_CONTAINS(
        LOWER(CONCAT(problem_type, ' ', problem_detail)),
        r'pothole|sidewalk|street|highway|bridge|traffic signal|bike lane'
    ) AS is_infrastructure_request,
    CASE
        WHEN LOWER(problem_detail) LIKE '%sidewalk%' THEN 'sidewalk'
        WHEN LOWER(problem_detail) LIKE '%street%' THEN 'street'
        WHEN LOWER(problem_detail) LIKE '%bike%' THEN 'bike'
        WHEN LOWER(problem_detail) LIKE '%highway%' THEN 'highway'
        ELSE 'other'
    END AS complaint_category
FROM problems
