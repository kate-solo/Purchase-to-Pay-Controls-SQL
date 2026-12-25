-- C1: Which paid items have more invoices than goods receipts, so at least one invoice has no delivery behind it?
-- Counts only: the log has no amount per invoice, and the item value on invoice rows is not reliable (see value_jump_check).
select
    item_id,
    'C1' as control_code,
    (net_invoices - net_receipts) || ' more invoices than goods receipts' as detail
from {{ ref('dim_purchase_item') }}
where is_paid
    and matching_rule like '3-way%'
    and net_receipts > 0                       -- no receipt at all is control C3
    and net_invoices > net_receipts
