-- One row per step on an item: what happened, when, by whom, and the value of the item at that moment.
select
    item_id,
    event_number::integer as event_number,
    activity,
    event_time::timestamptz at time zone 'UTC' as event_at,
    nullif(user_id, 'NONE') as user_id,
    case
        when user_id like 'batch%' then 'system'
        when user_id like 'user%' then 'person'
        else 'not recorded'
    end as actor_type,
    net_worth_eur::double as value_eur
from {{ source('raw', 'events') }}
