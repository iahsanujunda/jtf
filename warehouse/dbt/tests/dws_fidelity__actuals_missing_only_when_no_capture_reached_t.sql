-- An input read from the actuals may be `missing` only at a decision time T that no capture of
-- the actuals reached: none fetched on T's day at or before T. The marking excuses a decision
-- time from the completeness tests, so it has to rest on something other than the gap itself.
-- With a capture in time, a short day means the file came without its newest day, or the lag
-- was read wrongly, and that must fail.
{{ config(meta={'dagster': {'ref': {'name': 'dws_fidelity'}}}) }}

select
    f.decision_time,
    f.input,
    f.versions_read,
    f.versions_expected,
    count(*) as captures_in_time,
    min(c.known_at) as first_capture_that_day
from {{ ref('dws_fidelity') }} as f
inner join {{ ref('dwd_source_captures') }} as c
    on c.source = 'tepco_actuals'
    and date(c.known_at, 'Asia/Tokyo') = date(f.decision_time, 'Asia/Tokyo')
    and c.known_at <= f.decision_time
where f.fidelity = 'missing'
group by f.decision_time, f.input, f.versions_read, f.versions_expected
