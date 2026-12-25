-- C6: On which paid items did one person do two steps that should be done by two people?
with conflicts (step_1, step_2, detail) as (
    values
        ('Create Purchase Order Item', 'Release Purchase Order', 'ordered and approved'),
        ('Create Purchase Order Item', 'Record Goods Receipt', 'ordered and received'),
        ('Record Invoice Receipt', 'Remove Payment Block', 'booked and unblocked the invoice'),
        ('Record Invoice Receipt', 'Clear Invoice', 'booked and paid the invoice'),
        ('Remove Payment Block', 'Clear Invoice', 'unblocked and paid the invoice')
),

steps as (
    select distinct item_id, user_id, activity
    from {{ ref('fct_item_events') }}
    where actor_type = 'person' and (activity <> 'Clear Invoice' or is_payment)
)

select
    a.item_id,
    'C6' as control_code,
    string_agg(distinct c.detail, '; ' order by c.detail) as detail
from steps as a
inner join conflicts as c on a.activity = c.step_1
inner join steps as b on a.item_id = b.item_id and a.user_id = b.user_id and b.activity = c.step_2
inner join {{ ref('dim_purchase_item') }} as i on a.item_id = i.item_id
where i.is_paid
group by a.item_id
