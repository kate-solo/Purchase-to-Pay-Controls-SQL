-- How many paid items fail each control, what were they worth, and how many fail nothing else?
with paid as (
    select
        count(*) as all_items,
        count(*) filter (where matching_rule like '3-way%') as three_way_items
    from {{ ref('dim_purchase_item') }}
    where is_paid
),

failures as (
    select
        *,
        count(*) filter (where in_headline) over (partition by item_id) as rules_failed
    from {{ ref('fct_control_exceptions') }}
)

select
    c.control_code,
    c.control_name,
    c.in_headline,
    any_value(case when c.applies_to = '3-way items' then p.three_way_items else p.all_items end) as items_tested,
    count(f.item_id) as items_failed,
    count(f.item_id) / items_tested as share_failed,
    coalesce(sum(f.order_value_eur), 0) as order_value_eur,
    count(f.item_id) filter (where f.in_headline and f.rules_failed = 1) as failed_only_this
from {{ ref('dim_control') }} as c
cross join paid as p
left join failures as f using (control_code)
group by c.control_code, c.control_name, c.in_headline
