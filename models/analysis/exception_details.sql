-- What exactly went wrong inside each control?
select control_code, detail, count(*) as items, sum(order_value_eur) as order_value_eur
from {{ ref('fct_control_exceptions') }}
where control_code <> 'C2'                     -- C2 detail is a number of days, one line per value
group by control_code, detail
