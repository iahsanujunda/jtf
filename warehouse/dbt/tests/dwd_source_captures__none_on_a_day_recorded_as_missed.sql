-- A capture recorded as missed (the seed dim_missed_captures) has no file for that source and
-- day: a row there excuses its day in other tests, so one written for the wrong day, or for a
-- capture that did arrive, would hide a failure it has nothing to do with.
{{ config(meta={'dagster': {'ref': {'name': 'dwd_source_captures'}}}) }}

select g.source, g.extraction_date, c.source_file
from {{ ref('dim_missed_captures') }} as g
inner join {{ ref('dwd_source_captures') }} as c
    on c.source = g.source and c.extraction_date = g.extraction_date
