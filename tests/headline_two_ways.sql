-- The headline count must equal: items that fail only one control, plus items that fail two or more.
select h.items_failing, s.single, h.items_failing_two
from {{ ref('headline') }} as h
cross join (select sum(failed_only_this) as single from {{ ref('control_summary') }}) as s
where h.items_failing <> s.single + h.items_failing_two
