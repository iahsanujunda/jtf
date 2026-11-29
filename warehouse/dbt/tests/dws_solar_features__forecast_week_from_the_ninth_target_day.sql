-- The week's mean forecast needs the forecasts of the seven target days D−8 to D−2, so it is empty
-- on the first eight target days and on no other: a gap later would leave the scaled baseline
-- silently falling back to the plain mean. The one gap allowed is a named one: a live capture
-- recorded as missed (the seed dim_missed_captures) leaves its target day without a forecast, so
-- the week is empty on the seven target days that count it, and on those it must be empty. What
-- the week should be when a day of it is missing is not decided yet (docs/phase1/progress.md).
with numbered as (
    select
        decision_time,
        slot_start,
        forecast_ghi_w_m2,
        forecast_ghi_mean_7d_w_m2,
        dense_rank() over (order by target_day) as nth_target_day,
        -- A missed capture on day E leaves target day E+1 without a forecast
        exists(
            select 1
            from {{ ref('dim_missed_captures') }} as g
            where g.source = 'openmeteo_live'
                and date_add(g.extraction_date, interval 1 day)
                between date_sub(f.target_day, interval 8 day)
                and date_sub(f.target_day, interval 2 day)
        ) as week_has_a_missed_day
    from {{ ref('dws_solar_features') }} as f
)

select decision_time, slot_start, nth_target_day, week_has_a_missed_day
from numbered
where forecast_ghi_w_m2 is not null
    and (nth_target_day > 8 and not week_has_a_missed_day)
    != (forecast_ghi_mean_7d_w_m2 is not null)
