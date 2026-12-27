-- The seven days D−8 to D−2 are complete at T in both eras, as D−2 is (notebook 04, section 5.3):
-- every decision time must have the seven-day mean in all 48 slots.
-- The one exception is a decision time the morning's capture of the actuals did not reach, which
-- dws_fidelity marks `missing`: the mean is null unless all seven days are known, and it must be
-- marked. A decision time short of slots and not marked fails, and so does one marked with
-- nothing short.
{{ config(meta={'dagster': {'ref': {'name': 'dws_solar_features'}}}) }}

with marked as (
    select decision_time
    from {{ ref('dws_fidelity') }}
    where input = 'actuals_7d' and fidelity = 'missing'
)

select
    f.decision_time,
    count(f.solar_mean_7d_mw) as slots_known,
    logical_or(m.decision_time is not null) as marked_missing
from {{ ref('dws_solar_features') }} as f
left join marked as m on m.decision_time = f.decision_time
group by f.decision_time
having (count(f.solar_mean_7d_mw) < 48) != logical_or(m.decision_time is not null)
