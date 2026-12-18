-- Partner dimension: countries vs geopolitical aggregates. Aggregates overlap with the
-- countries they contain — filter on partner_type / flags in BI, never sum both.
-- partner_area classifies partner source codes, not reporter-relative trade relationships.
SELECT
    partner,
    partner_label,
    partner_type,
    partner_area,
    is_eu_member,
    is_extra_eu_aggregate,
    is_european
FROM {{ ref('int_partner') }}
