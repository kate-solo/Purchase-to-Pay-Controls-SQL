-- Counts must equal the numbers published with the data set; the independent same-person count may differ by 2% (it used fewer items).
{{ config(enabled=not var('sample', false) and not var('planted', false)) }}
select * from {{ ref('check_published_counts') }}
where abs(gap) > case when source like 'CKM%' then 0.02 else 0 end
