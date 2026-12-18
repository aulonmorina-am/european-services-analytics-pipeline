-- Layer schemas are set per folder in dbt_project.yml (+schema: staging|intermediate|marts).
-- Dev and prod targets write to separate prefixed schemas. Other targets retain their
-- own target.schema prefix, rather than falling through to production schemas.
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- elif target.name == 'dev' -%}
        dev_{{ custom_schema_name | trim }}
    {%- elif target.name == 'prod' -%}
        prod_{{ custom_schema_name | trim }}
    {%- else -%}
        {{ target.schema }}_{{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
