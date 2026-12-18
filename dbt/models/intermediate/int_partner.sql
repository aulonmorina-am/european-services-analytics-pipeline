-- Partner dimension: reporting/partner areas from the Eurostat PARTNER codelist.
-- Distinguishes single countries from geopolitical aggregates (extra-EU, rest of world, ...).
-- partner_area groups source codes; it is not a reporter-relative trade classification.
SELECT
    partner,
    partner_label,
    partner_type,
    partner_area,
    is_eu_member::boolean AS is_eu_member,
    is_extra_eu_aggregate::boolean AS is_extra_eu_aggregate,
    is_european::boolean AS is_european
FROM {{ ref('partners') }}
