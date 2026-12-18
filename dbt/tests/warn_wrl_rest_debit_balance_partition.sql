{{ config(severity='warn') }}

-- Debit and balance partner aggregates have published residuals beyond the
-- reconciliation tolerance. Keep the reporting-level discrepancies visible.
WITH partner_totals AS (
    SELECT
        f.geo,
        f.year,
        f.bop_item,
        f.flow_code,
        MAX(CASE WHEN f.partner = 'WRL_REST' THEN f.value_eur END) AS world_eur,
        MAX(CASE WHEN f.partner = 'EU27_2020' THEN f.value_eur END) AS intra_eu_eur,
        MAX(CASE WHEN f.partner = 'EXT_EU27_2020' THEN f.value_eur END) AS extra_eu_eur
    FROM {{ ref('fct_bop_services_trade') }} AS f
    INNER JOIN {{ ref('dim_geo') }} AS g
        ON f.geo = g.geo
    INNER JOIN {{ ref('bop_items') }} AS b
        ON f.bop_item = b.bop_item
    WHERE f.partner IN ('WRL_REST', 'EU27_2020', 'EXT_EU27_2020')
      AND (g.is_eu_member = TRUE OR f.geo = 'EU27_2020')
      AND b.is_reporting_level = TRUE
      AND f.flow_code IN ('DEB', 'BAL')
    GROUP BY f.geo, f.year, f.bop_item, f.flow_code
),
reconciled AS (
    SELECT
        geo,
        year,
        bop_item,
        flow_code,
        world_eur,
        intra_eu_eur,
        extra_eu_eur,
        world_eur - intra_eu_eur - extra_eu_eur AS difference_eur,
        GREATEST(1000000, ABS(world_eur) * 0.01) AS tolerance_eur
    FROM partner_totals
)
SELECT *
FROM reconciled
WHERE world_eur IS NOT NULL
  AND intra_eu_eur IS NOT NULL
  AND extra_eu_eur IS NOT NULL
  AND ABS(difference_eur) > tolerance_eur
