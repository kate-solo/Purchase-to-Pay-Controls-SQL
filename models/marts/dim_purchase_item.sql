-- One row per purchase order item: what it is, what was ordered, and how far it got.
with status as (
    select
        item_id,
        max(event_date) filter (where activity = 'Create Purchase Order Item') as order_date,
        max(value_eur) filter (where activity = 'Create Purchase Order Item') as order_value_eur,
        count(*) filter (where activity = 'Record Goods Receipt')
            - count(*) filter (where activity = 'Cancel Goods Receipt') as net_receipts,
        count(*) filter (where activity = 'Record Invoice Receipt')
            - count(*) filter (where activity = 'Cancel Invoice Receipt') as net_invoices,
        arg_max(value_eur, event_number) filter (where activity = 'Record Invoice Receipt') as invoice_value_eur,
        min(event_date) filter (where is_payment) as first_payment_date,
        coalesce(bool_or(is_payment), false) as is_paid
    from {{ ref('fct_item_events') }}
    group by item_id
)

select
    i.*,
    s.* exclude (item_id)
from {{ ref('stg_items') }} as i
inner join status as s using (item_id)
