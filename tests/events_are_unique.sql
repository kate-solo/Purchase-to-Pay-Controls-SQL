-- One step number per item: a repeated row would look like a second invoice or a second payment.
select item_id, event_number, count(*) as n from {{ ref('stg_events') }} group by all having count(*) > 1
