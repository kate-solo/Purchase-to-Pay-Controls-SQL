-- Every planted error must fail exactly its own control, and the clean look-alikes must fail nothing.
{{ config(enabled=var('planted', false)) }}
with found as (
    select item_id, string_agg(control_code, '+' order by control_code) as controls
    from {{ ref('fct_control_exceptions') }}
    group by item_id
)

select p.item_id, p.story, p.expected_control, f.controls
from {{ ref('planted_cases') }} as p
left join found as f using (item_id)
where coalesce(p.expected_control, '') <> coalesce(f.controls, '')
