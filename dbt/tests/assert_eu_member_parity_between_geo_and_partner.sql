SELECT
    COALESCE(g.geo, p.partner) AS code,
    g.is_eu_member AS geo_is_eu_member,
    p.is_eu_member AS partner_is_eu_member
FROM {{ ref('int_geo_area') }} AS g
FULL OUTER JOIN {{ ref('int_partner') }} AS p
    ON g.geo = p.partner
WHERE (g.is_eu_member = TRUE OR p.is_eu_member = TRUE)
  AND (
      g.geo IS NULL
      OR p.partner IS NULL
      OR g.is_eu_member IS DISTINCT FROM p.is_eu_member
  )
