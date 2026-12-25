-- One row per item and failed control: the audit list everything else is counted from.
with all_exceptions as (
    {% for c in ['c1_three_way_match', 'c2_invoice_before_order', 'c3_paid_without_goods',
                 'c4_changed_after_invoice', 'c5_possible_duplicate', 'c6_segregation_of_duties'] %}
    select item_id, control_code, detail from {{ ref(c) }}
    {{ 'union all' if not loop.last }}
    {% endfor %}
)

select
    e.item_id,
    e.control_code,
    e.detail,
    c.in_headline,
    i.order_value_eur
from all_exceptions as e
inner join {{ ref('dim_control') }} as c using (control_code)
inner join {{ ref('dim_purchase_item') }} as i using (item_id)
