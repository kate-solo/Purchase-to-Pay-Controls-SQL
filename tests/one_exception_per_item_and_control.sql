-- An item may fail several controls, but each control only once; otherwise counts and amounts are inflated.
select item_id, control_code, count(*) as n from {{ ref('fct_control_exceptions') }} group by all having count(*) > 1
