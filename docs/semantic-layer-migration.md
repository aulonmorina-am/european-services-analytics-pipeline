# Semantic layer migration audit

## Status

The Power BI model currently has 32 DAX measures and one calculated column in
`powerbi/european-services-analytics.SemanticModel/definition/tables/_MEASURES.tmdl`.
`TMDLScripts/Script 1.tmdl` is a saved script, not the active model definition.
The current 21 MetricFlow metrics have been extended to 34 so every DAX measure
has a MetricFlow counterpart. Twelve additions map previously uncovered DAX
formulas (including the calculated-column ratio); one helper metric supplies the
SI1/SI2/SI3 numerator used by ICT Category Share.

`Snowflake-Labs/dbt_semantic_view` version 1.0.6 materializes two native Snowflake
Semantic Views from SQL definitions. The package is a SQL passthrough and does
not translate MetricFlow YAML, so the SQL views mirror the MetricFlow definitions.
Both models are enabled for the `dev` and `prod` targets and land in
`DEV_SEMANTIC_VIEWS` / `PROD_SEMANTIC_VIEWS` respectively. They reach prod only
through the `dbt` GitHub Actions workflow on push to `main`, never by a manual
prod build. MetricFlow remains the source of truth; annual-grain runtime parity
is verified, with filter-context differences documented below.

## DAX-to-MetricFlow mapping

| Power BI DAX | MetricFlow metric | Assessment |
|---|---|---|
| Gross Services Trade | `bop_gross_services_trade_eur` | Same flow, service, reporter, and world-partner scope |
| Services Exports | `bop_exports_eur` | Same scope |
| Services Imports | `bop_imports_eur` | Same scope |
| Reported Trade Balance | `bop_balance_eur` | Same scope |
| Calculated Net Trade Balance | `bop_net_balance_eur` | Exports minus imports |
| Exports by Partner Country | `bop_exports_eur_by_partner` | Country partner breakdown |
| Services Exports (EU Members) | `bop_exports_eur_eu_members` | Added; EU member reporters, excludes aggregate reporter rows |
| Services Exports (Non-EU Reporters) | `bop_exports_eur_non_eu_reporters` | Added; non-EU reporters, excludes aggregate reporter rows |
| Export Growth (YoY) | `bop_exports_yoy_growth` | Same year-over-year calculation when grouped by year; DAX's max-selected-year fallback for totals/multi-selects is not identical |
| ICT Share of Services Exports | `bop_ict_exports_share` | Same ICT-flag numerator and reporting-level export denominator |
| Extra-EU Partner Share | `bop_extra_eu_exports_share` | Same country-only numerator (`IS_EU_MEMBER = false`) and country denominator; not reporter-relative `partner_area` |
| Total Observations | `bop_observations` | Counts observation keys |
| Missing Observations | `bop_missing_observations` | Counts rows flagged missing |
| ICT Total | `bop_ict_exports_eur` | Added |
| ICT Telecom Exports | `bop_ict_telecom_exports_eur` | Added; BOP item SI1, retaining the DAX filter scope |
| ICT Computer Exports | `bop_ict_computer_exports_eur` | Added; BOP item SI2, retaining the DAX filter scope |
| ICT Information Exports | `bop_ict_information_exports_eur` | Added; BOP item SI3, retaining the DAX filter scope |
| ICT Category Share | `bop_ict_category_exports_share` | Added; SI1/SI2/SI3 numerator over ICT exports |
| EU27 Services Exports | `bop_exports_eur_eu27` | Existing pre-computed EU27 aggregate-row metric |
| EU27 Services Imports | `bop_imports_eur_eu27` | Added |
| EU27 Net Balance | `bop_net_balance_eur_eu27` | Added; EU27 exports minus imports |
| EU27 Gross Services Trade | `bop_gross_services_trade_eur_eu27` | Added; exports plus imports |
| EU27 Exports by Partner Country | `bop_exports_eur_eu27_by_partner` | Added; country partners, no `WRL_REST` pin |
| Enterprise Gross Services Trade | `stec_gross_services_trade_eur` | Same STEC reporting-level, NACE, reporter, and world-partner scope |
| Enterprise Services Exports | `stec_exports_eur` | Same scope |
| Enterprise Services Imports | `stec_imports_eur` | Same scope |
| Enterprise Calculated Net Trade Balance | `stec_net_balance_eur` | Exports minus imports |
| Enterprise Export Growth (YoY) | `stec_exports_yoy_growth` | Same by-year calculation; DAX returns blank without one selected year while MetricFlow uses an offset metric |
| Information & Communication Share | `stec_j_sector_exports_share` | Formula matches when NACE is not filtering the visual; DAX removes NACE filters, while the current MetricFlow inputs do not |
| Enterprise Total Observations | `stec_observations` | Counts observation keys |
| Enterprise Missing Observations | `stec_missing_observations` | Counts rows flagged missing |
| Enterprise EU27 Services Exports | `stec_exports_eur_eu27` | Existing pre-computed EU27 aggregate-row metric |

The calculated column `Computer Share of ICT` is used by a card visual and
computes `[ICT Computer Exports] / [ICT Total]`. It maps to
`bop_ict_computer_exports_share` as a contextual metric, but a calculated column
is frozen at model refresh and therefore will not react to report slicers like a
metric does. Keep it until the card's intended filter behavior is confirmed.

## Validation and Power BI cutover

The dev-target build succeeded for both Semantic Views. `dbt parse`,
`mf validate-configs`, and warehouse validation of the MetricFlow semantic
models, dimensions, entities, measures, and metrics passed with no errors or
warnings. An annual-grain comparison for 2022–2024 matched all 75 BOP
metric/year values and all 27 STEC metric/year values between MetricFlow and the
Snowflake Semantic Views (zero mismatches).

That comparison verifies the shared annual aggregation, not every report filter
combination. Two DAX-context differences remain: YoY DAX falls back to the
maximum selected year for totals or multi-selects, while MetricFlow is a
year-grain offset metric; the STEC NACE J DAX removes NACE filters, while the
current MetricFlow numerator/denominator retain query dimensions. The
`Computer Share of ICT` calculated column is also refresh-time data, unlike its
contextual metric replacement. Resolve or explicitly accept these differences
before claiming complete DAX parity.

The Microsoft Snowflake connector documents Import, DirectQuery, and native SQL.
It does not document semantic-view metric discovery in its Navigator flow. A
native query can call `SEMANTIC_VIEW(...)`, but that is not yet a validated
drop-in for the report's current fact/dimension model and interactive visuals.
Therefore this change does not replace the current Power BI model or delete DAX
measures. First validate a DirectQuery/native-query pattern with the existing
report filters and aggregations; do not use an unverified custom connector.

References: [dbt Semantic View package](https://hub.getdbt.com/Snowflake-Labs/dbt_semantic_view/latest/),
[Snowflake `CREATE SEMANTIC VIEW`](https://docs.snowflake.com/en/sql-reference/sql/create-semantic-view),
[Snowflake Semantic View querying](https://docs.snowflake.com/en/user-guide/views-semantic/querying),
and [Microsoft Snowflake connector](https://learn.microsoft.com/en-us/power-query/connectors/snowflake).
