-- Every decision time has a fidelity for each of its four inputs: an absent one would leave a
-- run's fidelity unknown, not exact. A decision time whose live capture is recorded as missed
-- (the seed dim_missed_captures) read no weather, so it has the other three and no fourth; a
-- run of it is counted as degraded (ads_ml_runs). The two inputs read from the actuals always
-- have their row: one the capture did not reach says `missing` there, with what it did read.
{{ config(meta={'dagster': {'ref': {'name': 'dws_fidelity'}}}) }}

with decisions as (
    select distinct decision_time from {{ ref('dws_decision_slots') }}
)

select d.decision_time, count(distinct f.input) as inputs, count(distinct g.extraction_date) as missed
from decisions as d
left join {{ ref('dws_fidelity') }} as f on f.decision_time = d.decision_time
left join {{ ref('dim_missed_captures') }} as g
    on g.source = 'openmeteo_live'
    and g.extraction_date = date(d.decision_time, 'Asia/Tokyo')
group by d.decision_time
having count(distinct f.input) != 4 - count(distinct g.extraction_date)
    or countif(f.input = 'weather' and g.extraction_date is not null) > 0
