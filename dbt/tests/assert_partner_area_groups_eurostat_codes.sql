WITH expected AS (
    SELECT
        'EA20' AS partner,
        'EU_AGGREGATE' AS partner_area,
        'aggregate' AS partner_type,
        FALSE AS is_extra_eu_aggregate
    UNION ALL SELECT 'EA21', 'EU_AGGREGATE', 'aggregate', FALSE
    UNION ALL SELECT 'EXT_EA20', 'EXTRA_EA', 'aggregate', FALSE
    UNION ALL SELECT 'EXT_EA21', 'EXTRA_EA', 'aggregate', FALSE
    UNION ALL SELECT 'EXT_EA_NAL', 'EXTRA_EA', 'aggregate', FALSE
    UNION ALL SELECT 'EXT_EU27_2020', 'EXTRA_EU', 'aggregate', TRUE
    UNION ALL SELECT 'EXT_EU_NAL', 'EXTRA_EU', 'aggregate', TRUE
    UNION ALL SELECT 'FZ', 'OTHER_AGGREGATE', 'aggregate', FALSE
),
actual AS (
    SELECT
        partner,
        partner_area,
        partner_type,
        is_extra_eu_aggregate
    FROM {{ ref('int_partner') }}
)
SELECT
    e.partner
FROM expected AS e
INNER JOIN actual AS a
    ON e.partner = a.partner
WHERE a.partner_area IS DISTINCT FROM e.partner_area
    OR a.partner_type IS DISTINCT FROM e.partner_type
    OR a.is_extra_eu_aggregate IS DISTINCT FROM e.is_extra_eu_aggregate
