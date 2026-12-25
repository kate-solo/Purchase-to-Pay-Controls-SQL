-- C2: Which paid items carry a supplier invoice dated before the order existed, so the purchase was approved after the fact?
select
    i.item_id,
    'C2' as control_code,
    max(date_diff('day', e.event_date, i.order_date)) || ' days before the order' as detail
from {{ ref('dim_purchase_item') }} as i
inner join {{ ref('fct_item_events') }} as e using (item_id)
where i.is_paid
    and e.activity = 'Vendor creates invoice'
    and e.event_date < i.order_date
    and e.event_date >= i.order_date - interval 365 day   -- older dates (1948, 1993...) are typing errors, not early invoices
group by i.item_id
