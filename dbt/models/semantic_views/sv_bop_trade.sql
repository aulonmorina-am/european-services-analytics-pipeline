{{ config(
    materialized='semantic_view',
    schema='semantic_views',
    enabled=target.name in ('dev', 'prod')
) }}

TABLES (
  bop AS (
    SELECT
      f.observation_key,
      f.year,
      f.year_start,
      f.bop_item AS service_code,
      s.bop_item_label AS service_label,
      s.parent_bop_item AS parent_service_code,
      s.service_level,
      s.is_reporting_level AS service_is_reporting_level,
      s.is_ict_service,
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
    FROM {{ ref('fct_bop_services_trade') }} AS f
    LEFT JOIN {{ ref('dim_year') }} AS y
      ON f.year = y.year
    LEFT JOIN {{ ref('dim_service') }} AS s
      ON f.bop_item = s.bop_item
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
  bop.value_eur AS value_eur,
  bop.observation_key AS observation_key
)
DIMENSIONS (
  bop.year AS year,
  bop.year_start AS year_start,
  bop.is_latest_year AS is_latest_year,
  bop.service_code AS service_code,
  bop.service AS bop.service_label,
  bop.parent_service_code AS parent_service_code,
  bop.service_level AS service_level,
  bop.service_is_reporting_level AS service_is_reporting_level,
  bop.is_ict_service AS is_ict_service,
  bop.flow_code AS flow_code,
  bop.flow_group AS flow_group,
  bop.flow AS bop.flow_label,
  bop.flow_direction AS flow_direction,
  bop.partner_code AS partner_code,
  bop.partner AS bop.partner_label,
  bop.partner_type AS partner_type,
  bop.partner_area AS partner_area,
  bop.partner_is_eu_member AS partner_is_eu_member,
  bop.is_extra_eu_aggregate AS is_extra_eu_aggregate,
  bop.partner_is_european AS partner_is_european,
  bop.geo_code AS geo_code,
  bop.reporter AS bop.reporter_label,
  bop.is_eu_aggregate AS is_eu_aggregate,
  bop.geo_is_eu_member AS geo_is_eu_member,
  bop.geo_is_european AS geo_is_european,
  bop.is_value_missing AS is_value_missing,
  bop.obs_flag AS obs_flag,
  bop.conf_status AS conf_status,
  bop.last_update AS last_update
)
METRICS (
  bop.bop_gross_services_trade_eur AS SUM(IFF(
    bop.flow_direction IN ('exports', 'imports')
      AND bop.service_is_reporting_level
      AND NOT bop.is_eu_aggregate
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_observations AS COUNT(bop.observation_key),
  bop.bop_missing_observations AS COUNT_IF(bop.is_value_missing),
  bop.bop_exports_eur AS SUM(IFF(
    bop.flow_direction = 'exports'
      AND bop.service_is_reporting_level
      AND NOT bop.is_eu_aggregate
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_imports_eur AS SUM(IFF(
    bop.flow_direction = 'imports'
      AND bop.service_is_reporting_level
      AND NOT bop.is_eu_aggregate
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_balance_eur AS SUM(IFF(
    bop.flow_direction = 'balance'
      AND bop.service_is_reporting_level
      AND NOT bop.is_eu_aggregate
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_net_balance_eur AS bop.bop_exports_eur - bop.bop_imports_eur,
  bop.bop_exports_yoy_growth AS
    (bop.bop_exports_eur - LAG(bop.bop_exports_eur) OVER (
      PARTITION BY EXCLUDING bop.year, bop.year_start
      ORDER BY bop.year_start
    ))
      / NULLIF(LAG(bop.bop_exports_eur) OVER (
        PARTITION BY EXCLUDING bop.year, bop.year_start
        ORDER BY bop.year_start
      ), 0),
  bop.bop_ict_exports_eur AS SUM(IFF(
    bop.flow_direction = 'exports'
      AND bop.service_is_reporting_level
      AND bop.is_ict_service
      AND NOT bop.is_eu_aggregate
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_ict_exports_share AS
    bop.bop_ict_exports_eur / NULLIF(bop.bop_exports_eur, 0),
  PRIVATE bop.bop_extra_eu_exports_eur AS SUM(IFF(
    bop.flow_direction = 'exports'
      AND bop.service_is_reporting_level
      AND NOT bop.is_eu_aggregate
      AND bop.partner_type = 'country'
      AND NOT bop.partner_is_eu_member,
    bop.value_eur,
    NULL
  )),
  PRIVATE bop.bop_country_exports_eur AS SUM(IFF(
    bop.flow_direction = 'exports'
      AND bop.service_is_reporting_level
      AND NOT bop.is_eu_aggregate
      AND bop.partner_type = 'country',
    bop.value_eur,
    NULL
  )),
  bop.bop_extra_eu_exports_share AS
    bop.bop_extra_eu_exports_eur / NULLIF(bop.bop_country_exports_eur, 0),
  bop.bop_exports_eur_by_partner AS SUM(IFF(
    bop.flow_direction = 'exports'
      AND bop.service_is_reporting_level
      AND NOT bop.is_eu_aggregate
      AND bop.partner_type = 'country',
    bop.value_eur,
    NULL
  )),
  bop.bop_exports_eur_eu_members AS SUM(IFF(
    bop.flow_direction = 'exports'
      AND bop.service_is_reporting_level
      AND bop.geo_is_eu_member
      AND NOT bop.is_eu_aggregate
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_exports_eur_non_eu_reporters AS SUM(IFF(
    bop.flow_direction = 'exports'
      AND bop.service_is_reporting_level
      AND NOT bop.geo_is_eu_member
      AND NOT bop.is_eu_aggregate
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_ict_telecom_exports_eur AS SUM(IFF(
    bop.flow_direction = 'exports'
      AND bop.service_code = 'SI1'
      AND NOT bop.is_eu_aggregate
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_ict_computer_exports_eur AS SUM(IFF(
    bop.flow_direction = 'exports'
      AND bop.service_code = 'SI2'
      AND NOT bop.is_eu_aggregate
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_ict_information_exports_eur AS SUM(IFF(
    bop.flow_direction = 'exports'
      AND bop.service_code = 'SI3'
      AND NOT bop.is_eu_aggregate
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_ict_category_exports_eur AS SUM(IFF(
    bop.flow_direction = 'exports'
      AND bop.service_code IN ('SI1', 'SI2', 'SI3')
      AND NOT bop.is_eu_aggregate
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_ict_category_exports_share AS
    bop.bop_ict_category_exports_eur / NULLIF(bop.bop_ict_exports_eur, 0),
  bop.bop_ict_computer_exports_share AS
    bop.bop_ict_computer_exports_eur / NULLIF(bop.bop_ict_exports_eur, 0),
  bop.bop_exports_eur_eu27 AS SUM(IFF(
    bop.flow_direction = 'exports'
      AND bop.service_is_reporting_level
      AND bop.geo_code = 'EU27_2020'
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_imports_eur_eu27 AS SUM(IFF(
    bop.flow_direction = 'imports'
      AND bop.service_is_reporting_level
      AND bop.geo_code = 'EU27_2020'
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_net_balance_eur_eu27 AS
    bop.bop_exports_eur_eu27 - bop.bop_imports_eur_eu27,
  bop.bop_gross_services_trade_eur_eu27 AS SUM(IFF(
    bop.flow_direction IN ('exports', 'imports')
      AND bop.service_is_reporting_level
      AND bop.geo_code = 'EU27_2020'
      AND bop.partner_code = 'WRL_REST',
    bop.value_eur,
    NULL
  )),
  bop.bop_exports_eur_eu27_by_partner AS SUM(IFF(
    bop.flow_direction = 'exports'
      AND bop.service_is_reporting_level
      AND bop.geo_code = 'EU27_2020'
      AND bop.partner_type = 'country',
    bop.value_eur,
    NULL
  ))
)
