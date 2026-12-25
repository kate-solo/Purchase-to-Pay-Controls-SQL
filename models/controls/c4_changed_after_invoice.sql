-- C4: Where was the price or quantity of an order changed while an invoice was already open, so the order was made to fit the bill?
select
    i.item_id,
    'C4' as control_code,
    string_agg(distinct lower(e.activity), ' and ' order by lower(e.activity)) as detail
from {{ ref('dim_purchase_item') }} as i
inner join {{ ref('fct_item_events') }} as e using (item_id)
where i.is_paid
    and e.activity in ('Change Price', 'Change Quantity')
    and e.open_invoices > 0                    -- cancel the invoice first, then change the order: that is the correct route
group by i.item_id
