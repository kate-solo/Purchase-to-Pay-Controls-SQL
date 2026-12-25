-- Do our totals equal the numbers published with the data set, and the same-person count of an independent analysis?
with ours as (
    select 'purchase documents' as metric, count(distinct purchase_document) as our_count from {{ ref('stg_items') }}
    union all select 'items', count(*) from {{ ref('stg_items') }}
    union all select 'events', count(*) from {{ ref('stg_events') }}
    union all select 'activities', count(distinct activity) from {{ ref('stg_events') }}
    union all select 'people', count(distinct user_id) from {{ ref('stg_events') }} where actor_type = 'person'
    union all select 'system users', count(distinct user_id) from {{ ref('stg_events') }} where actor_type = 'system'
    union all
    select 'completed items ordered and received by one person', count(distinct a.item_id)
    from {{ ref('stg_events') }} as a
    inner join {{ ref('stg_events') }} as b using (item_id, user_id)
    where a.activity = 'Create Purchase Order Item' and b.activity = 'Record Goods Receipt' and a.actor_type = 'person'
        and a.item_id in (
            select e.item_id from {{ ref('stg_events') }} as e inner join {{ ref('stg_items') }} as i using (item_id)
            where e.activity = 'Clear Invoice' or (i.matching_rule = 'Consignment' and e.activity = 'Record Goods Receipt')
        )
)

select p.metric, p.published_count, o.our_count, o.our_count / p.published_count - 1 as gap, p.source
from {{ ref('published_counts') }} as p
inner join ours as o using (metric)
