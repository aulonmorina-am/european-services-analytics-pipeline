{{ config(
    materialized='semantic_view',
    schema='semantic_views',
    enabled=target.name in ('dev', 'prod')
) }}

TABLES (
  stec AS (
    SELECT
      f.observation_key,
      f.year,
      f.year_start,
      f.characteristic_key,
      f.characteristic_type,
      f.characteristic_code,
      f.characteristic_is_reporting_level,
      c.characteristic_label,
      f.nace_r_2 AS nace_code,
      n.nace_r_2_label AS nace_label,
      n.is_reporting_level AS nace_is_reporting_level,
      f.flow_code,
      fl.flow_group,
      fl.flow_label,
      fl.flow_direction,
      f.partner AS partner_code,
      p.partner_label,
      p.partner_type,
      p.partner_area,
      p.is_eu_member AS partner_is_eu_member,
      p.is_extra_eu_aggregate,
      p.is_european AS partner_is_european,
      f.geo AS geo_code,
      g.geo_label AS reporter_label,
      g.is_eu_aggregate,
      g.is_eu_member AS geo_is_eu_member,
      g.is_european AS geo_is_european,
      y.is_latest_year,
      f.value_eur,
      f.is_value_missing,
      f.obs_flag,
      f.conf_status,
      f.last_update
    FROM {{ ref('fct_stec_services_trade') }} AS f
    LEFT JOIN {{ ref('dim_year') }} AS y
      ON f.year = y.year
    LEFT JOIN {{ ref('dim_enterprise_characteristic') }} AS c
      ON f.characteristic_key = c.characteristic_key
    LEFT JOIN {{ ref('dim_nace_activity') }} AS n
      ON f.nace_r_2 = n.nace_r_2
    LEFT JOIN {{ ref('dim_flow') }} AS fl
      ON f.flow_code = fl.flow_code
    LEFT JOIN {{ ref('dim_partner') }} AS p
      ON f.partner = p.partner
    LEFT JOIN {{ ref('dim_geo') }} AS g
      ON f.geo = g.geo
  )
  PRIMARY KEY (observation_key)
)
FACTS (
  stec.value_eur AS value_eur,
  stec.observation_key AS observation_key
)
DIMENSIONS (
  stec.year AS year,
  stec.year_start AS year_start,
  stec.is_latest_year AS is_latest_year,
  stec.characteristic_key AS characteristic_key,
  stec.characteristic_type AS characteristic_type,
  stec.characteristic_code AS characteristic_code,
  stec.characteristic AS stec.characteristic_label,
  stec.characteristic_is_reporting_level AS characteristic_is_reporting_level,
  stec.nace_code AS nace_code,
  stec.nace_activity AS stec.nace_label,
  stec.nace_is_reporting_level AS nace_is_reporting_level,
  stec.flow_code AS flow_code,
  stec.flow_group AS flow_group,
  stec.flow AS stec.flow_label,
  stec.flow_direction AS flow_direction,
  stec.partner_code AS partner_code,
  stec.partner AS stec.partner_label,
  stec.partner_type AS partner_type,
  stec.partner_area AS partner_area,
  stec.partner_is_eu_member AS partner_is_eu_member,
  stec.is_extra_eu_aggregate AS is_extra_eu_aggregate,
  stec.partner_is_european AS partner_is_european,
  stec.geo_code AS geo_code,
  stec.reporter AS stec.reporter_label,
  stec.is_eu_aggregate AS is_eu_aggregate,
  stec.geo_is_eu_member AS geo_is_eu_member,
  stec.geo_is_european AS geo_is_european,
  stec.is_value_missing AS is_value_missing,
  stec.obs_flag AS obs_flag,
  stec.conf_status AS conf_status,
  stec.last_update AS last_update
)
METRICS (
  stec.stec_gross_services_trade_eur AS SUM(IFF(
    stec.flow_direction IN ('exports', 'imports')
      AND stec.characteristic_is_reporting_level
      AND stec.nace_is_reporting_level
      AND NOT stec.is_eu_aggregate
      AND stec.partner_code = 'WRL_REST',
    stec.value_eur,
    NULL
  )),
  stec.stec_observations AS COUNT(stec.observation_key),
  stec.stec_missing_observations AS COUNT_IF(stec.is_value_missing),
  stec.stec_exports_eur AS SUM(IFF(
    stec.flow_direction = 'exports'
      AND stec.characteristic_is_reporting_level
      AND stec.nace_is_reporting_level
      AND NOT stec.is_eu_aggregate
      AND stec.partner_code = 'WRL_REST',
    stec.value_eur,
    NULL
  )),
  stec.stec_imports_eur AS SUM(IFF(
    stec.flow_direction = 'imports'
      AND stec.characteristic_is_reporting_level
      AND stec.nace_is_reporting_level
      AND NOT stec.is_eu_aggregate
      AND stec.partner_code = 'WRL_REST',
    stec.value_eur,
    NULL
  )),
  stec.stec_net_balance_eur AS stec.stec_exports_eur - stec.stec_imports_eur,
  stec.stec_exports_yoy_growth AS
    (stec.stec_exports_eur - LAG(stec.stec_exports_eur) OVER (
      PARTITION BY EXCLUDING stec.year, stec.year_start
      ORDER BY stec.year_start
    ))
      / NULLIF(LAG(stec.stec_exports_eur) OVER (
        PARTITION BY EXCLUDING stec.year, stec.year_start
        ORDER BY stec.year_start
      ), 0),
  PRIVATE stec.stec_j_sector_exports_eur AS SUM(IFF(
    stec.flow_direction = 'exports'
      AND stec.characteristic_is_reporting_level
      AND stec.nace_is_reporting_level
      AND stec.nace_code = 'J'
      AND NOT stec.is_eu_aggregate
      AND stec.partner_code = 'WRL_REST',
    stec.value_eur,
    NULL
  )),
  stec.stec_j_sector_exports_share AS
    stec.stec_j_sector_exports_eur / NULLIF(stec.stec_exports_eur, 0),
  stec.stec_exports_eur_eu27 AS SUM(IFF(
    stec.flow_direction = 'exports'
      AND stec.characteristic_is_reporting_level
      AND stec.nace_is_reporting_level
      AND stec.geo_code = 'EU27_2020'
      AND stec.partner_code = 'WRL_REST',
    stec.value_eur,
    NULL
  ))
)
