-- How few items does an auditor have to open to cover half of the money on the exception list?
with listed as (
    select distinct item_id, order_value_eur
    from {{ ref('fct_control_exceptions') }}
    where in_headline
),

ranked as (
    select
        row_number() over (order by order_value_eur desc, item_id) as items_opened,
        sum(order_value_eur) over (order by order_value_eur desc, item_id) / sum(order_value_eur) over () as share_of_value
    from listed
)

select items_opened, share_of_value
from ranked
where items_opened in (10, 50, 100, 500, 1000, 5000)
