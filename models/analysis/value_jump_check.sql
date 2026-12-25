-- Is an item value above the order value on an invoice row a real overrun? No: it is a whole multiple, and it is gone again at payment.
with invoice_rows as (
    select
        e.item_id,
        i.item_type,
        e.value_eur / i.order_value_eur as multiple,
        round(e.value_eur / i.order_value_eur) / i.order_value_eur as rounding_room     -- values are published in whole euros
    from {{ ref('fct_item_events') }} as e
    inner join {{ ref('dim_purchase_item') }} as i using (item_id)
    where e.activity = 'Record Invoice Receipt' and i.is_paid and i.order_value_eur > 0 and i.matching_rule like '3-way%'
        and e.value_eur > i.order_value_eur
),

payment_rows as (
    select item_id, bool_and(e.value_eur = i.order_value_eur) as back_to_order_value
    from {{ ref('fct_item_events') }} as e
    inner join {{ ref('dim_purchase_item') }} as i using (item_id)
    where e.is_payment
    group by item_id
)

select
    count(*) as invoice_rows_above_order,
    count(distinct item_id) as items,
    count(distinct item_id) filter (where item_type = 'Service') as service_items,
    count(*) filter (where rounding_room < 0.1) as rows_testable,
    count(*) filter (where rounding_room < 0.1 and abs(multiple - round(multiple)) <= greatest(rounding_room, 0.001)) as rows_whole_multiple,
    count(distinct item_id) filter (where p.back_to_order_value) as items_back_to_order_value_at_payment
from invoice_rows
inner join payment_rows as p using (item_id)
