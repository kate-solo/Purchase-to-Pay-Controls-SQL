-- One row per purchase order item, with readable flags and the matching rule the company set for it.
select
    item_id,
    purchase_document,
    item_type,
    document_type,
    company,
    vendor,
    coalesce(nullif(trim(spend_area), ''), 'Not classified') as spend_area,
    needs_goods_receipt = 'true' as needs_goods_receipt,
    needs_receipt_before_invoice = 'true' as needs_receipt_before_invoice,
    item_category,
    case
        when item_category = 'Consignment' then 'Consignment'
        when item_category = '2-way match' then '2-way'
        when item_category = '3-way match, invoice after GR' then '3-way, goods first'
        when item_category = '3-way match, invoice before GR' then '3-way, invoice may come first'
    end as matching_rule
from {{ source('raw', 'items') }}
