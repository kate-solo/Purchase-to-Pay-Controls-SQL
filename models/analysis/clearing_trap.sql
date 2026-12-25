-- How wrong is the "paid without goods" count if every "Clear Invoice" is read as a payment?
select
    count(distinct e.item_id) as naive_items,
    count(distinct e.item_id) filter (where e.is_payment) as correct_items
from {{ ref('fct_item_events') }} as e
inner join {{ ref('dim_purchase_item') }} as i using (item_id)
where e.activity = 'Clear Invoice' and e.open_receipts <= 0 and i.matching_rule like '3-way%'
