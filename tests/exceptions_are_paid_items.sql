-- The question is about payments, so an unpaid item can never be in the list.
select e.item_id from {{ ref('fct_control_exceptions') }} as e inner join {{ ref('dim_purchase_item') }} as i using (item_id) where not i.is_paid
