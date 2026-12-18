SELECT
    partner,
    partner_area,
    is_extra_eu_aggregate
FROM {{ ref('int_partner') }}
WHERE is_extra_eu_aggregate = TRUE
  AND partner_area IN ('EU_MEMBER', 'EU_AGGREGATE', 'EU_INSTITUTION')
