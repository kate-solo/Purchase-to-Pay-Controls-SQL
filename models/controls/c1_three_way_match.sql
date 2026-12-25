-- C1: Which paid items have more invoices than goods receipts, or an invoice value above the order value?
select
    item_id,
    'C1' as control_code,
    case when net_invoices > net_receipts then 'more invoices than goods receipts' else 'invoice value above order value' end as detail
from {{ ref('dim_purchase_item') }}
where is_paid
    and matching_rule like '3-way%'
    and net_receipts > 0                       -- no receipt at all is control C3
    and (net_invoices > net_receipts or invoice_value_eur > order_value_eur)
