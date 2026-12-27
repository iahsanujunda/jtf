-- Lags use D−2 because it is complete at T in both eras (notebook 04, section 5.3): every
-- decision time must see all 48 slots of it.
-- Wind comes in the same file, so it is held to the same.
-- The one exception is a decision time the morning's capture of the actuals did not reach, which
-- dws_fidelity marks `missing`: its slots stay empty, and it must be marked. A decision time
-- short of slots and not marked fails, and so does one marked with nothing short.
{{ config(meta={'dagster': {'ref': {'name': 'dws_solar_features'}}}) }}

with marked as (
    select decision_time
    from {{ ref('dws_fidelity') }}
    where input = 'actuals_d2' and fidelity = 'missing'
)

select
    f.decision_time,
    count(f.solar_d2_mw) as slots_known,
    count(f.wind_d2_mw) as wind_slots_known,
    logical_or(m.decision_time is not null) as marked_missing
from {{ ref('dws_solar_features') }} as f
left join marked as m on m.decision_time = f.decision_time
group by f.decision_time
having (count(f.solar_d2_mw) < 48 or count(f.wind_d2_mw) < 48) != logical_or(m.decision_time is not null)
