{{ config(severity='warn') }}

WITH bop_coverage AS (
    SELECT
        'BOP' AS fact_name,
        f.geo AS reporter,
        f.year,
        f.flow_code,
        COUNT(*) AS observation_count,
        COUNT(f.value_eur) AS non_null_value_count
    FROM {{ ref('fct_bop_services_trade') }} AS f
    INNER JOIN {{ ref('dim_service') }} AS s
        ON f.bop_item = s.bop_item
    WHERE f.partner = 'WRL_REST'
      AND s.is_reporting_level = TRUE
    GROUP BY f.geo, f.year, f.flow_code
),
stec_coverage AS (
    SELECT
        'STEC' AS fact_name,
        f.geo AS reporter,
        f.year,
        f.flow_code,
        COUNT(*) AS observation_count,
        COUNT(f.value_eur) AS non_null_value_count
    FROM {{ ref('fct_stec_services_trade') }} AS f
    INNER JOIN {{ ref('dim_enterprise_characteristic') }} AS c
        ON f.characteristic_key = c.characteristic_key
    INNER JOIN {{ ref('dim_nace_activity') }} AS n
        ON f.nace_r_2 = n.nace_r_2
    WHERE f.partner = 'WRL_REST'
      AND c.is_reporting_level = TRUE
      AND n.is_reporting_level = TRUE
    GROUP BY f.geo, f.year, f.flow_code
)
SELECT
    fact_name,
    reporter,
    year,
    flow_code,
    observation_count,
    non_null_value_count
FROM bop_coverage
WHERE non_null_value_count = 0

UNION ALL

SELECT
    fact_name,
    reporter,
    year,
    flow_code,
    observation_count,
    non_null_value_count
FROM stec_coverage
WHERE non_null_value_count = 0
