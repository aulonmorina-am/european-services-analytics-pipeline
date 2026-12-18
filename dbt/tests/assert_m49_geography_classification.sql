WITH expected_partner AS (
    SELECT 'AL' AS partner, TRUE AS is_european
    UNION ALL SELECT 'CY', FALSE
    UNION ALL SELECT 'EL', TRUE
    UNION ALL SELECT 'RU', TRUE
    UNION ALL SELECT 'TR', FALSE
    UNION ALL SELECT 'UK', TRUE
    UNION ALL SELECT 'XK', CAST(NULL AS BOOLEAN)
),
expected_geo AS (
    SELECT 'CY' AS geo, FALSE AS is_european
    UNION ALL SELECT 'EU27_2020', FALSE
    UNION ALL SELECT 'TR', FALSE
    UNION ALL SELECT 'XK', CAST(NULL AS BOOLEAN)
)
SELECT
    'partner' AS dimension_name,
    e.partner AS code
FROM expected_partner AS e
INNER JOIN {{ ref('int_partner') }} AS p
    ON e.partner = p.partner
WHERE p.is_european IS DISTINCT FROM e.is_european

UNION ALL

SELECT
    'geo' AS dimension_name,
    e.geo AS code
FROM expected_geo AS e
INNER JOIN {{ ref('int_geo_area') }} AS g
    ON e.geo = g.geo
WHERE g.is_european IS DISTINCT FROM e.is_european

UNION ALL

SELECT
    'shared' AS dimension_name,
    g.geo AS code
FROM {{ ref('int_geo_area') }} AS g
INNER JOIN {{ ref('int_partner') }} AS p
    ON g.geo = p.partner
WHERE g.is_european IS DISTINCT FROM p.is_european
