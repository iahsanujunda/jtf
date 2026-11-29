-- Every daylight slot of every decision time has the area's forecast radiation: dws_weather
-- holds weather at T for all of them, at every point, so an empty one here means a point was
-- lost on the way to the area's figure. A decision time whose live capture is recorded as missed
-- (the seed dim_missed_captures) is passed over: it had no weather, and a run answers it from
-- the model's fallback.
{{ config(meta={'dagster': {'ref': {'name': 'dws_solar_features'}}}) }}

select f.decision_time, f.slot_start
from {{ ref('dws_solar_features') }} as f
inner join {{ ref('dim_daylight') }} as d on d.slot_start = f.slot_start
left join {{ ref('dim_missed_captures') }} as g
    on g.source = 'openmeteo_live'
    and g.extraction_date = date(f.decision_time, 'Asia/Tokyo')
where not d.is_night and f.forecast_ghi_w_m2 is null and g.extraction_date is null
