# The dashboard's foundation: changes

What the code is before this step, what it will be after, the tests, and where the build departed from this plan. The decisions it rests on (`D1` to `D17`) are in the [README](README.md); the screens are on the [board](mockups/board.png).

## Before

As of `4dd3a8e` on `main`.

| Area | What exists |
| --- | --- |
| `dashboard/` | A README. No app |
| Warehouse | No `ads_dash_*` model. What the two sections need is there: `dwd_source_captures` (one row per daily fetch), the seed `dim_missed_captures` (a miss and its reason), `ads_ml_outcome_solar` (every prediction met by its label, with its day's sky), `ads_ml_runs` (every run) |
| Capture schedules | In two places, neither of them the warehouse: Terraform's `capture_sources` (the cron of each job) and `FRESHNESS` in `jtf/src/jtf/orchestration/raw.py` (Dagster's deadlines) |
| `jtf.storage` | `Store.put_new` only: every write is create-only, as the raw bucket requires |
| Orchestration | dbt's models as assets keyed `<layer>/<name>`, ADS grouped by application. Nothing exports anything |
| Terraform | `forecast_env` (capture) and `warehouse` (datasets, the models bucket). No public service, no bucket for snapshots |
| CI and release | `ci.yml`: jobs `jtf`, `warehouse`, `e2e`, `deploy`, each on its paths. `release.yml`: one job, the pipeline's image, after approval |
| Settings | `deploy/contract/settings.example.env` names nothing for the dashboard |

## After

### 1. The schedule, in the warehouse

A seed, `dim_capture_schedule`: one row per source and due time.

| Column | Example |
| --- | --- |
| `source` | `tepco_area_forecast_next_day` |
| `label` | TEPCO area forecast, next day |
| `due_time` | `19:00:00` (JST) |
| `grace_minutes` | 30 |

Twelve rows: the seven 08:45 sources (15 minutes), `jepx_spot` at 11:00 (30), and the two next-day sources at 19:00 and 22:00 (30). The grace is healthchecks.io's, as [phase 1's progress doc](../../phase1/progress.md) records it.

The schedule now lives in three places. A test holds the seed to Terraform's `capture_sources`, which stays the one that decides when a job runs.

### 2. The tables

Five dbt models in `warehouse/dbt/models/ads/`, application `dash`, so Dagster groups them as `ads_dash`. Every figure a page shows is a column here, rounded here.

**`ads_dash_capture_day`**: one row per source and day, from the source's first capture to the newest day any source was captured.

```sql
-- due: each source's due moments on each day, from the seed
-- hit: for each due moment, the first fetch at or after it on that day
select
    source, label, day,
    string_agg(format_time('%H:%M', due_time), ' and ' order by due_time) as schedule,
    array_agg(format_timestamp('%H:%M', fetched_at, 'Asia/Tokyo') ignore nulls order by due_at) as fetched,
    case
        when missed.reason is not null                    then 'missed'
        when day < first_capture_day                      then 'not_started'
        when logical_and(fetched_at <= grace_until)       then 'on_time'
        when logical_and(fetched_at is not null)          then 'late'
        else 'pending'
    end as status,
    min(if(fetched_at is null, grace_until, null)) as pending_until,
    missed.reason
```

`pending` is the one status the table can't finish: whether a capture not yet seen is still due or already missed depends on the time, and no model reads the clock. The export, which is given its time, turns `pending` into `due` or `missed` by comparing it with `pending_until`. That is the only thing the export decides.

**`ads_dash_score_solar`**, one row: the cards. **`ads_dash_score_day_solar`**, one row per day. **`ads_dash_score_sky_solar`**, one row per kind of day. **`ads_dash_score_slot_solar`**, one row per day and half hour.

All four read `ads_ml_outcome_solar` for two runs: the newest finished backtest of `lgbm_quantiles` and of `mean_7d_scaled` in `ads_ml_runs` that cover the period. The period and the window are dbt variables, `dash_score_from` and `dash_score_to` (2026-07-01 to 2026-10-31, the held-back months); the window is the period's last 30 days.

| Column (day table) | Meaning |
| --- | --- |
| `day`, `sky` | The target day and its kind |
| `ours_pct`, `rule_pct` | Mean absolute miss on daylight half-hours, as a share of capacity, one decimal |
| `closer_pts` | `rule_pct − ours_pct` |
| `in_range_pct` | Share of daylight half-hours inside the range |

The slot table carries `slot`, `slot_end`, `low_mw`, `forecast_mw`, `high_mw`, `actual_mw`, `rule_mw`, `in_range`, `miss_mw`, `rule_miss_mw` and `closer_mw`, for the half-hours from 04:30 to 18:30. The card table carries `ours_pct`, `rule_pct`, `closer_pct`, `closer_priced_pct`, `in_range_pct`, `range_target_pct`, `range_state` (`ok`, or `check` under the target), `days`, `days_closer`, `source` (`backtest`), and the two run IDs.

`mean_7d_scaled` appears here under the name `rule`; the page calls it the best simple rule.

### 3. The export

A new package, `jtf/src/jtf/dash/`, and a command, `jtf dash export --at <time>`.

```python
SECTIONS = {
    "captures": Section(version=1, table="ads_dash_capture_day", fields=(...)),
    "score": Section(
        version=1, tables={"cards": ..., "days": ..., "sky": ..., "slots": ...}, fields={...}
    ),
}
```

- **One query per table, naming its columns.** A column added to a table reaches no snapshot until it is added to `fields`, and a test fails when the two differ
- **`--at` is the export's time:** it resolves `pending` and is written into each file as `exported_at`. It is passed in, never read from the clock inside the function
- **Files** ([D14](README.md)): `snapshots/<day>/captures.json`, `snapshots/<day>/score.json`, `snapshots/<day>/manifest.json` (`{"exported_at", "sections": {"captures": 1, "score": 1}}`) and `snapshots/days.json` (the days that have a manifest, newest first)
- **`Store.put`, which overwrites,** is added beside `put_new` and used only here: a day's files are replaced until the day ends ([D15](README.md)). The raw bucket's account still can't overwrite, which is IAM's doing, not the method's
- **A Dagster asset, `dash/snapshot`,** downstream of the five tables, in the group `dash`. It calls the same function with the run's start time
- **A setting, `JTF_DASH_URL`:** `gs://<project>-dashboard` in prod, a local folder in tests. Unset, the asset is absent, so a worktree's Dagster exports nothing

### 4. The app

`dashboard/`: Vite, React 19, TypeScript, MUI 7 under a theme of its own, d3-scale. No chart library ([D8](README.md)).

```
dashboard/
├── src/
│   ├── theme.ts            the palette and its roles
│   ├── format.ts           numbers, dates: formatting only
│   ├── data.ts             fetch days.json, a day's manifest and its sections; types per section version
│   ├── App.tsx             header, the two pages, the day picker, the footer's attribution
│   ├── bidders/            ScoreCards, CloserByDay, DayBlocks, ByKindOfDay
│   ├── operators/          CaptureRows, MissedCaptures
│   └── parts/              Card, Term, Legend, Tooltip, StatusCell, useWidth
├── fixtures/               two days' snapshots, cut from real rows, committed
├── tests/browser/          Playwright: both pages at phone and desktop sizes
├── server.mjs              serves dist/ and the two data paths
└── Dockerfile              build stage, then node:22-slim with dist/ and server.mjs
```

- **A section the day's manifest doesn't list is not drawn,** and a section version the app doesn't know shows as unavailable, so an older day opens as it was
- **The day picker** lists `days.json`; the newest is the default. The header shows `exported_at`
- **`server.mjs`** ([D13](README.md)) answers `GET /data/days.json` and `GET /data/<YYYY-MM-DD>/<section>.json`, the second only for a name matching `^[a-z_]+$`, by reading the bucket named in `DASH_BUCKET`; everything else is a file from `dist/` or the app's index. No other method, no query string read
- **`npm run dev`** serves `fixtures/` under the same two paths

### 5. The service

A Terraform module, `deploy/terraform/modules/dashboard`, used by `envs/prod`:

| Resource | Setting |
| --- | --- |
| Bucket `<project>-dashboard` | Private, uniform access, no public member |
| Service account `jtf-dashboard` | `roles/storage.objectViewer` on that bucket. Nothing else, on anything |
| Cloud Run service `jtf-dashboard` | Runs as `jtf-dashboard`; `allUsers` may invoke; 0 to 2 instances; 256 MiB; the image under the registry's tag `dashboard-prod` |
| The release account | May deploy this one service |

Snapshots are written by whoever runs Dagster, which today is the owner's own login; a pipeline account comes with step 2.

**Release** ([D16](README.md), [D17](README.md)): `release.yml` gains two jobs, run when `dashboard/` changes. `dashboard-preview`, behind the `prod` environment's approval: build the image, deploy it as a revision tagged `preview` with no traffic, print its address. `dashboard-promote`, behind a second approval: move the traffic to that revision and the tag `dashboard-prod` to its image.

**CI:** a `dashboard` job on `dashboard/**`: `npm ci`, type check, Vitest, the browser tests.

### 6. Docs that change with it

`dashboard/README.md` (how it is built, run and tested), the PRD (the app has an image of its own; `ads_dash_*`), `warehouse/dbt/models/ads/README.md`, the orchestration README, `deploy/README.md`, the workflows' README, `settings.example.env`, `docs/workflow.md` (the dashboard's release).

## Tests

| File | Proves |
| --- | --- |
| `warehouse/dbt/models/ads/_ads__models.yml` (unit tests) | `ads_dash_capture_day`: on time inside the grace, late after it, missed from the seed, pending with its `pending_until`, not started before the first capture, two due times in one day. `ads_dash_score_day_solar`: `closer_pts` on a planted day; night half-hours left out |
| `warehouse/dbt/tests/` (data tests) | One row per source and day; every source of the seed has rows; the card table has one row; its `ours_pct` equals the daily rows' mean over the window, to the rounding |
| `jtf/tests/test_capture_schedule.py` | The seed's due times equal the cron of each job in Terraform's `capture_sources`, and every scheduled source has a row |
| `jtf/tests/test_dash_export.py` | A snapshot's fields equal `SECTIONS`, and fail when a column is added to a table without being listed; `pending` becomes `due` before `pending_until` and `missed` after; the same `--at` twice writes identical files; `days.json` lists a day once |
| `jtf/tests/test_storage.py` | `put` overwrites; `put_new` still refuses |
| `jtf/tests/test_orchestration.py` | `dash/snapshot` exists with `JTF_DASH_URL` set and is absent without it |
| `dashboard/src/**/*.test.tsx` | Each part renders its fixture: a status cell's mark for each status, a card's state, the blocks' stem only where the range missed |
| `dashboard/tests/browser/` | Both pages at phone and desktop sizes with no horizontal scroll; a section missing from a day's manifest is not drawn; the older fixture day opens with its own figures; the term's definition opens on focus |
| `dashboard/server.test.mjs` | The two data paths answer; a section name with a dot or a slash is refused; no other path reaches the bucket |
| `deploy` job in CI | The new module passes `terraform fmt -check` and `validate` |
| By hand, once, in prod | As `jtf-dashboard`: a BigQuery table, the raw bucket and a secret are each refused |

Each new test is seen to fail first, by removing what it guards.

## Order of pull requests

1. **The schedule and the tables** (sections 1 and 2), tried on real data with `make try`
2. **The export** (section 3)
3. **The app on fixtures** (section 4), with CI's `dashboard` job
4. **The service and its release** (section 5); the owner applies the Terraform
5. **Real data:** the first snapshots, the refusals checked, captures of the build beside the mockups, the docs of section 6

## Departures

None yet.
