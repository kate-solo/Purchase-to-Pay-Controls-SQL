-- C5: Which orders were invoiced by the same supplier, on the same day, for the same total, as an earlier order? A lead, not proof.
with invoiced_orders as (
    select
        i.purchase_document,
        i.vendor,
        e.event_date as invoice_date,
        sum(i.order_value_eur) as invoiced_value_eur
    from {{ ref('dim_purchase_item') }} as i
    inner join (
        select distinct item_id, event_date
        from {{ ref('fct_item_events') }}
        where activity = 'Vendor creates invoice'
    ) as e using (item_id)
    where i.is_paid
    group by all
),

numbered as (
    select
        *,
        row_number() over (partition by vendor, invoice_date, invoiced_value_eur order by purchase_document) as copy_number
    from invoiced_orders
    where invoiced_value_eur > 0
)

select distinct
    i.item_id,
    'C5' as control_code,
    'same supplier, day and total as another order' as detail
from numbered as n
inner join {{ ref('dim_purchase_item') }} as i using (purchase_document)
inner join {{ ref('fct_item_events') }} as e
    on i.item_id = e.item_id and e.activity = 'Vendor creates invoice' and e.event_date = n.invoice_date
where n.copy_number > 1 and i.is_paid          -- the first order of each group is not an exception
