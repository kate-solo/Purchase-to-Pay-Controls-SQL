-- Where do the failures concentrate: which kind of purchase fails which control, and how often?
select
    i.item_type,
    count(distinct i.item_id) as paid_items,
    count(distinct i.item_id) filter (where e.in_headline) / paid_items as share_failing,
    {% for c in ['C1', 'C2', 'C3', 'C4', 'C6'] %}
    count(distinct i.item_id) filter (where e.control_code = '{{ c }}') / paid_items as share_{{ c | lower }}{{ ',' if not loop.last }}
    {% endfor %}
from {{ ref('dim_purchase_item') }} as i
left join {{ ref('fct_control_exceptions') }} as e using (item_id)
where i.is_paid
group by i.item_type
