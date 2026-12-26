{#
  How exact each decision time's inputs are: per decision time and input, how many versions T read
  and how many of them are approximate (notebooks/06_warehouse_against_sources.ipynb, section 3;
  PRD, Fidelity). Fidelity comes from what T actually read, not from a date: just after capture
  start, T can still read history.

  - actuals_d2: the versions of D−2's slots current at T, which persistence reads. A rule-dated
    version is approximate: its value is today's, any later correction built in
  - weather: what dws_weather serves at T. Only the live capture has a capture start, so the
    history sources (Previous Runs, Single Runs) are approximate
  - capacity: the releases dws_capacity's line goes through, as known at T. A rule-dated release
    whose files are unchanged since its known_at is exact: its figures are the published ones and
    the rule never dates it early, so it is as precise as a capture

  - actuals_7d: the versions of the slots of D−8 to D−2 current at T, delivered and curtailed,
    which the seven-day mean reads. Approximate while any of the seven days was read from history

  The two inputs read from the actuals have a known size: 48 half-hours of D−2, and 672 values
  for the week (seven days, 48 half-hours, delivered and curtailed). Where T read fewer, the input
  is `missing`, not exact: the morning's capture of the actuals was refused or came after T, and
  a value is known from its fetch, so no later capture fills that decision time. Such a decision
  time keeps its row, with what it did read. Weather and capacity have no fixed size; a decision
  time that read no weather has no weather row (dim_missed_captures).

  A run is exact at T only where every input its model reads is (ads_ml_runs).
#}

with decisions as (
    select distinct decision_time, target_day from {{ ref('dws_decision_slots') }}
),

actuals_d2 as (
    select
        d.decision_time,
        d.target_day,
        'actuals_d2' as input,
        48 as versions_expected,
        count(v.slot_start) as versions_read,
        countif(v.basis = 'rule') as approximate_versions
    from decisions as d
    left join {{ ref('dwd_tepco_actuals') }} as v
        on
            v.measure = 'solar'
            and date(v.slot_start, 'Asia/Tokyo') = date_sub(d.target_day, interval 2 day)
            and {{ as_of('v', 'd.decision_time') }}
    group by d.decision_time, d.target_day
),

actuals_7d as (
    select
        d.decision_time,
        d.target_day,
        'actuals_7d' as input,
        7 * 48 * 2 as versions_expected,
        count(w.slot_start) as versions_read,
        countif(w.basis = 'rule') as approximate_versions
    from decisions as d
    left join {{ ref('dwd_tepco_actuals') }} as w
        on
            w.measure in ('solar', 'solar_curtailed')
            and date(w.slot_start, 'Asia/Tokyo')
            between date_sub(d.target_day, interval 8 day) and date_sub(d.target_day, interval 2 day)
            and {{ as_of('w', 'd.decision_time') }}
    group by d.decision_time, d.target_day
),

weather as (
    select
        decision_time,
        target_day,
        'weather' as input,
        cast(null as int64) as versions_expected,
        count(*) as versions_read,
        countif(source != 'live') as approximate_versions
    from {{ ref('dws_weather') }}
    group by decision_time, target_day
),

capacity as (
    select
        c.decision_time,
        c.target_day,
        'capacity' as input,
        cast(null as int64) as versions_expected,
        count(*) as versions_read,
        countif(
            r.basis = 'rule'
            and not r.known_at >= greatest(r.a_last_modified, r.b_last_modified)
        ) as approximate_versions
    from {{ ref('dws_capacity') }} as c
    inner join {{ ref('dwd_capacity_releases') }} as r
        on
            r.ref_date between c.oldest_ref_date and c.newest_ref_date
            and {{ as_of('r', 'c.decision_time') }}
    group by c.decision_time, c.target_day
),

inputs as (
    select * from actuals_d2
    union all
    select * from actuals_7d
    union all
    select * from weather
    union all
    select * from capacity
)

select
    decision_time,
    target_day,
    input,
    versions_expected,
    versions_read,
    approximate_versions,
    case
        when versions_read < versions_expected then 'missing'
        when approximate_versions = 0 then 'exact'
        else 'approximate'
    end as fidelity
from inputs
