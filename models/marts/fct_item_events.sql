-- One row per step on an item, with the number of goods receipts and invoices still open at that moment (cancellations taken off).
with running as (
    select
        *,
        (event_at at time zone 'UTC' at time zone 'Europe/Amsterdam')::date as event_date,
        sum(case activity when 'Record Goods Receipt' then 1 when 'Cancel Goods Receipt' then -1 else 0 end) over so_far as open_receipts,
        sum(case activity when 'Record Invoice Receipt' then 1 when 'Cancel Invoice Receipt' then -1 else 0 end) over so_far as open_invoices
    from {{ ref('stg_events') }}
    window so_far as (partition by item_id order by event_number)
)

select
    *,
    -- "Clear Invoice" also closes a cancelled invoice. It is a payment only if an invoice is still open.
    activity = 'Clear Invoice' and open_invoices > 0 as is_payment
from running
