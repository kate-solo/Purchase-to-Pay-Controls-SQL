-- What share of paid items fails at least one control, by number and by order value?
with flags as (
    select
        i.item_id,
        i.order_value_eur,
        coalesce(bool_or(e.in_headline), false) as fails_rule,
        count(e.item_id) > 0 as fails_rule_or_lead,
        count(e.item_id) filter (where e.in_headline) >= 2 as fails_two_rules
    from {{ ref('dim_purchase_item') }} as i
    left join {{ ref('fct_control_exceptions') }} as e using (item_id)
    where i.is_paid
    group by i.item_id, i.order_value_eur
)

select
    count(*) as paid_items,
    count(*) filter (where fails_rule) as items_failing,
    items_failing / paid_items as share_failing,
    sum(order_value_eur) filter (where fails_rule) as value_failing_eur,
    value_failing_eur / sum(order_value_eur) as share_of_value_failing,
    count(*) filter (where fails_two_rules) as items_failing_two,
    count(*) filter (where fails_rule_or_lead) / paid_items as share_failing_with_duplicate_leads
from flags
