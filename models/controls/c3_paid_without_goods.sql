-- C3: Which items were paid at a moment when no goods receipt was on the books, although the order requires one?
select
    i.item_id,
    'C3' as control_code,
    case when i.net_receipts > 0 then 'goods booked in after payment' else 'still no goods on the books' end as detail
from {{ ref('dim_purchase_item') }} as i
inner join {{ ref('fct_item_events') }} as e using (item_id)
where i.matching_rule like '3-way%'
    and e.is_payment
    and e.open_receipts <= 0
group by i.item_id, i.net_receipts
