# Phase 2: the daily forecast in prod, monitored

**Status: draft of 2026-12-04, not agreed.** The [decisions](#decisions) marked *open* are the owner's to settle; each carries a proposal. Until they are settled, the steps that depend on them are a proposal too.

**Goal:** every morning before the 10:00 auction, the system publishes a solar forecast for tomorrow in prod autonomously, with its fallback when an input is missing, and with the monitoring that says whether it can be trusted. One rule shapes the phase: **no forecast runs in prod without its monitoring**, so the two are built together, proven together on replayed days, and switched on together. The dashboard is public and grows with the pipeline: each step ends by showing what it built on a page, so there is something usable after every step.

This is the working plan for phase 2 and is meant to be complete on its own. The [PRD](../prd.md) holds the overall design; [phase 1's plan](../phase1/README.md) and [its progress doc](../phase1/progress.md) are the record of what this phase stands on. Where the work stands right now is in [progress.md](progress.md).

## Done when

1. A forecast for D is published every day before 09:30 JST on D−1, autonomously, each one saying which fallback level it used
2. **Seven consecutive green days:** on each, the forecast published on time, every blocking check passed, and the monitoring was live throughout
3. A replayed fault scenario is flagged by the monitoring on the day it was injected, not before and not after
4. The outside watchdog and the fallback job are tested by stopping what they guard against: with the orchestrator off, the watchdog alerts and the fallback job publishes
5. A restore drill has passed for everything that can't be rebuilt from the raw files: the raw files themselves, and the state of whatever runs the chain and tracks the models
6. A candidate model has gone through the release path once: backtest gate, shadow beside the live model, promotion by a pull request, and a rollback tried
7. The public dashboard shows every step's result on real days: tomorrow's forecast for those who bid, the system's health for those who operate it; and it can reach nothing but its own snapshots
8. The PRD, [workflow.md](../workflow.md) and AGENTS.md describe what was built: the PRD's hosting section still describes a VM that was dropped on 2026-11-21

## Scope

**In:** what runs the morning chain autonomously; the daily run with the fallback ladder; the record of what was published; the fallback job and the outside watchdog; checks that block publication; evaluation after actuals land; accuracy and drift as dbt models; the model health card; the public dashboard, its tables and snapshots, grown a section at a time with each step; a durable home for training records and model files; the release gate, shadow runs and promotion; one tuned candidate to send through them; a second copy of the raw bucket and a restore drill; the follow-ups phase 1 left ([step 0](#work-plan)).

**Out:** the price model (phase 3); the remaining fault scenarios as write-ups, beyond the ones the done checks need (phase 4); AI triage; the optimism gap; the fork guide and `make init`; tomorrow's price curve on the bidder's page (phase 3).

## What phase 1 hands over

| Piece | State | What phase 2 needs from it |
| --- | --- | --- |
| Capture | 12 jobs in prod on schedules, each with its health check | A guard against Open-Meteo's daily limit; one more day of forecast per capture, for fallback level 1 |
| Parse and warehouse | In prod, written by Dagster on one laptop from `main` | To run autonomously; a parse that is safe to run twice |
| Features | `dws_solar_features`, one definition for backtests and the live run | The week's mean of the forecast when a day of it is missing |
| Model | `lgbm_quantiles`: nine inputs, default settings, skill 0.14 against the strongest baseline (0.10 on the held-back months) | A stored, versioned model the daily run loads; tuning, as the first candidate through the gate |
| Fallback | Levels 0 (the live capture) and 2 (the seven-day mean with its learned range); every prediction marked with its level | Level 1, an older forecast that still covers the day |
| Runs | One mechanism (`jtf.ml.replay`): backtest, what-if, reproduce; every run recorded in `ads_ml_runs` | A fourth mode, the daily run, and a record of which run was published for each day |
| Time machine | Determinism, future poison, backfill stability, reproduce and one day end to end, in CI | To replay the daily run and its monitoring over past days: this phase's staging |
| Release path | The image built once after approval and put on the capture jobs by digest | The same image running the pipeline, so that a run is pinned by digest and a reproduce no longer needs a checkout |
| Tracking | MLflow on one laptop | A durable home |
| Dashboard | A brief ([dashboard.md](../dashboard.md)) | Its foundation first (step 1), then a section with every step |

## Work plan

Each step is worked in a folder of its own, `docs/phase2/NN-name/`, as [How a step is worked](#how-a-step-is-worked) describes. This table is the roadmap; a step's folder holds its decisions, its open questions and its progress.

| # | Step | The pipeline gains | The dashboard gains | Done check |
| --- | --- | --- | --- | --- |
| 0 | **Phase 1's follow-ups** | The checks that waited for the calendar and the housekeeping, listed [below](#step-0-phase-1s-follow-ups) | Nothing | Each item closed or given a date, in the progress doc |
| 1 | **[The dashboard's foundation](01-dashboard-foundation/README.md)** | The first `ads_dash_*` tables; the daily snapshot export to a bucket of its own; the app's skeleton; the public service that can read only that bucket | Operator's page: captures. Bidder's page: *How we did*, from the backtests that exist, labelled as backtests | The public address shows both sections from real snapshots; a past day opens as it looked then; the service's account is refused everything but its bucket |
| 2 | **What runs the morning chain autonomously** | A parse that is safe to run twice. Then a spike in the dev project of the options under [The morning chain](#the-morning-chain), on the real chain, measured. The decision, and the PRD's architecture rewritten to match | Operator's page: *This morning*, whether the chain ran and when. From here the dashboard updates without the laptop | The chosen option has run the chain from new captures to rebuilt features and a fresh snapshot, from the image, three mornings in a row with the laptop off |
| 3 | **The daily run, proven on replay** | `jtf daily` and its Dagster job ([The daily run](#the-daily-run)). Fallback level 1. The publication record. The model loaded from a stored file named by a pointer. All of it replayed over every day since capture start, in dev | Bidder's page: *Tomorrow*, with its level, shown on replayed days and marked as such | The daily run replayed over 2026-11-16 to now gives one publication per day, each at the level its inputs allowed; the days with the missed capture come out degraded and marked; the same day run twice publishes once |
| 4 | **Inputs a daily run can't do without** | Two notebooks, then their fixes: what the week's mean of the forecast is when a day is missing; how to keep the weather capture clear of the daily limit. The weather-delay check of step 0 decides whether the live run reads a fresher model run | Operator's page: a missed capture and the target days it degraded | No target day reads an input empty without being marked for it; a refused weather capture is retried before 09:00 |
| 5 | **Monitoring, proven on replay** | Check results in a table; the checks that block publication; evaluation after actuals land; accuracy per day and drift as dbt models; a snapshot of what each published run read; the health card's four answers ([Monitoring](#monitoring)) | Operator's page: checks, model health, accuracy over time, drift | Replayed over the same days: the late-weather fault injected on one day is flagged on that day and no other; accuracy per day equals the backtest's figures for those days |
| 6 | **Live in prod** | The schedule, the watchdog's 09:30 check, the fallback job and its own schedule, alerts to the owner. A game day: the orchestrator stopped before decision time | Both pages on live days; *How we did* reads published forecasts instead of backtests | The first published forecast; the game day's write-up; then the count to seven green days starts |
| 7 | **Model release** | A durable home for training records and model files; `deploy/models.yaml` and the pointer; the gate; a shadow run beside the live one; monthly retraining; a tuned candidate sent through all of it; a rollback | Operator's page: the candidate beside the live model | The candidate is promoted or refused by the gate with its reasons recorded; a rollback restores the earlier model's forecasts the next morning |
| 8 | **Backups and the restore drill** | A daily copy of the raw bucket into another project; exports of whatever state steps 2 and 7 introduced; the restore runbook, run once | Operator's page: when the last backup was made | The drill restores into scratch and the restored copy equals the original |
| 9 | **Imbalance prices** (if in this phase: see [decisions](#decisions)) | A notebook on the source and its corrections; capture, parser, DWD with versions | Bidder's page: the true cost in place of the stand-in | The yen figures marked *settled* where the price is final, *provisional* elsewhere |
| 10 | **[An address TEPCO accepts for the capture jobs](10-tepco-capture-address/README.md)** (not planned: TEPCO refuses the jobs since 2026-12-20) | The TEPCO jobs leave through a network of their own with one reserved address; the captures lost are recorded and the warehouse caught up | Nothing new: *Captures* shows the gap when it is built | Seven days of TEPCO captures with none taken by hand; every lost capture a row of `dim_missed_captures` |

### Order of work

The order follows one rule: after every step something new is usable, and visible on the dashboard.

1. **Step 10** is split around step 1, though it came last: its catch-up first, since the warehouse stands still without it; its network after the dashboard has a public address, which the message to TEPCO is to carry. Until then the TEPCO sources are captured from the laptop
2. **Step 0** runs beside everything else: most of it waits on the calendar or on the owner, and none of it blocks
3. **Step 1** first of the planned steps: every later step ends by adding a section to the dashboard, so its foundation has to exist. It needs nothing that isn't built: phase 1 already produces what its first two sections show. Until step 2 it updates only when the laptop is on, and each page says when its data was exported
4. **Step 2** next, because every later step runs on its answer. The parse made safe to run twice comes before the spike: every option needs it, and so does the fallback job
5. **Steps 3 and 5 are built on replay, in dev, before anything is scheduled in prod.** The time machine can run the daily chain over every morning since 2026-11-16 as that morning knew it, so the forecast and its monitoring are both seen working, and failing, on real days before the first live one. This is how the rule "no forecast in prod without its monitoring" is kept without building blind
6. **Step 4** between them, because its fixes change what the replayed days show
7. **Step 6** switches both on. Seven green days take at least a week of calendar, so steps 7 and 8 are built while the count runs

### How a step is worked

The same loop for every step, taken from practice on another project and kept light: this one has one developer and a small backlog.

1. **A folder, `docs/phase2/NN-name/`, whose `README.md` is the entry point:** a status line, the goal, success criteria that each say how they are checked (a test, a query, a screen), what is out of scope, decisions numbered `D1`, `D2`, …, open questions numbered `Q1`, `Q2`, … each with the default taken if nobody answers, a dated progress log (newest first) and an index of the folder
2. **Statuses:** *Proposed* (written, not agreed), *Approved* (the blocking questions settled; building can start), *Building* (a pull request open or merged), *Built* (live, the departures recorded, the docs that describe today brought up to date), *Dropped* (with the reason). A built folder is history: a later change is a new step
3. **Research is a numbered notebook** in `notebooks/`, as always; the step's README links it
4. **A screen starts as a mockup,** in the step's `mockups/`: a throwaway prototype on fixture snapshots, captured at phone and desktop sizes and laid out on one board, today beside after. The design is settled from the board. The prototype is never committed; the fixture of a built screen is
5. **`changes.md` when code changes:** *Before* (as of a named commit), *After* (the target, with SQL and code sketches), *Tests* (by file), and *Departures* (what the plan said, what was built instead, why, which pull request), filled in while building. *After* is never rewritten to match the build
6. **Small pull requests,** each leaving `main` working. A pull request that makes a component's README false corrects it: those READMEs say how the system works today, and the PRD says what it is meant to be
7. **When built:** captures of the real screens beside the mockups, the departures finished, the roadmap row and the progress doc updated

### Step 0: phase 1's follow-ups

| Item | Whose | When |
| --- | --- | --- |
| The real delay of each weather model: Single Runs fetched again for the days since capture start, matched against the 08:45 captures. If the delays allow, the live run reads a fresher model run (feeds step 4) | A notebook | Now: due early December |
| The first captured capacity release (end of June 2026): `basis = captured`, `known_at` at the first fetch holding both files, no rule-dated release moved | A check query | By mid-December |
| The 10:00 gate closure read in JEPX's trading guide itself: the 09:00 decision time rests on secondary sources | A notebook section, quoted | Before step 6 |
| Data terms: read on 2026-12-23 for all four sources, with their credits and conditions in [ATTRIBUTION.md](../../ATTRIBUTION.md). Left: the sources' rules on links, and a LICENSE file, Apache-2.0 or MIT | The owner's choices | Before the dashboard's address is shared: with step 1 |
| healthchecks.io: cron and grace for `jtf-tepco-demand-outlook-recapture`; `jtf-tepco-actuals-recapture` resumed; `jtf-meti-fit-capacity` has its cron | Owner | Now |
| Dev's old tables (`ods`, `dev_*`) dropped | On the owner's word | After 2026-12-13 |
| Two worktrees of merged branches, about forty merged branches, MLflow's doubled `mean_7d` entry | Owner, or on the owner's word | When convenient |
| A check that tells when `dwd_tepco_actuals` first holds a correction ([notebook 15](../../notebooks/15_do_tepco_actuals_change.ipynb), Still open) | With step 5's checks | Step 5 |

## The morning chain

What has to happen between the captures at 08:45 and the auction at 10:00:

| JST | What |
| --- | --- |
| 08:45 | The capture jobs store the morning's files (already in prod) |
| 08:50 | The new files are parsed into ODS; DWD and DWS rebuild |
| 09:00 | Decision time `T`. Everything the forecast reads is as known at this moment |
| 09:05 | The daily run: features at `T`, the ladder, the audit, publication |
| 09:30 | The watchdog's deadline. No publication by now: an alert, and the fallback job has already run |
| 10:00 | The auction closes |

**What any answer needs first: a parse that is safe to run twice.** Today a parse appends without a lock, so two runners load the same file twice; the rule so far is "one Dagster at a time". That rule can't hold once a second runner exists by design: the fallback job, a retry, a scheduler that starts a job twice (seen on 2026-11-16). To be proven in step 2: each file's load claimed by a deterministic BigQuery job ID made from its path, table and parser version, so that the second attempt is refused by BigQuery itself.

**The options for what runs the chain.** No VM: no machine is managed by hand (decided 2026-11-21). Dagster stays the orchestrator: assets are thin wrappers, so the choice here is where its processes live, not what the pipeline is.

| Option | How | For | Against, to be measured in the spike |
| --- | --- | --- | --- |
| A daemon started for each capture window | Cloud Scheduler starts a Cloud Run job after each window (08:45, 11:00, 19:00, 22:00); it runs Dagster's daemon until the sensors have caught up and their runs finished, then exits | Pays only for minutes; the agreed starting point | Not how Dagster is meant to run: knowing when it is "done" is ours to write. Its state must live outside the job, so a Postgres database (Cloud SQL, about $10 a month, always on) |
| An always-on worker | The daemon and code location as a Cloud Run service or worker pool with one instance that never scales down; the UI reached through a proxy | Dagster as designed; sensors and schedules behave as on the laptop | About 1.5 GB held all month (measured on the laptop: daemon 882 MB, code location 373 MB, webserver 89 MB), plus the same database. Probably most of the budget |
| Dagster+ | Dagster's hosted control plane; our runs in our project | No database, no daemon to keep alive, a login on the UI | A subscription; the pipeline's schedule depends on a service outside GCP; less to learn about running Dagster |
| A plain job, Dagster for the rest | `jtf daily` on Cloud Scheduler is the whole deadline path. Dagster stays where it is, for rebuilds, backtests and lineage | Nothing on the deadline path but one job; no database. The job must exist anyway, as the fallback | The morning's lineage is not in Dagster unless the job reports to it; two ways to run the same chain |

**Proposal:** build the plain job first, since every option needs it as the fallback and it proves the chain runs from the image. Then spike the daemon per window, with the always-on worker as its fallback, as agreed on 2026-11-21. The plain job stays as the fallback job either way. Dagster+ is priced for comparison and not spiked unless both fail.

**What the spike must answer:** how long from the capture to rebuilt features; whether a run killed halfway leaves the warehouse consistent; how the laptop's UI reads the same state; what it costs a month; whether every parse still rebuilds `dws_weather` (about 3 GB a day on the laptop, doubled by a second runner), which Dagster's data versions on dbt assets might end.

## The daily run

One function in `jtf`, called by the Dagster job and by `jtf daily`, so the fallback job runs the same code:

1. **Make ready.** The morning's captures parsed, DWD and DWS built to `T`. Whatever is late is not waited for: the forecast runs on the clock
2. **Choose a level,** from what is known at `T`:

   | Level | Used when | Forecast |
   | --- | --- | --- |
   | 0 | The 08:45 weather capture covers all of D's daylight | The model, on the live run |
   | 1 | It doesn't, and an older capture does | The model, on the older forecast, its range widened by what a day's staleness costs (to be measured in a notebook) |
   | 2 | No capture covers D | The seven-day mean with its learned range |
   | None | The actuals the mean needs are missing too | Nothing is published; the watchdog alerts |

   Level 1 needs each capture to reach one day further (`forecast_days` 3 to 4), and so becomes possible one day after that change is released
3. **Write.** Predictions under a new run ID, mode `daily`, one row in `ads_ml_runs`, as every run does
4. **Audit.** The checks that block ([Monitoring](#monitoring)). A failed audit of the model's answer drops to the next level and audits again
5. **Publish.** One row appended to a publication table: target day, run ID, level, the time, on time or late. The published forecast is a view: each day's newest publication joined to its run's predictions. Nothing published is ever overwritten; a late or repeated run adds a row
6. **Tell the watchdog.** A ping to the forecast's own health check, whose deadline is 09:30

**Which model.** The daily run loads the model file a pointer names (`deploy/models.yaml`, mirrored to the models bucket), never trains at the deadline and never asks the tracking server. The first one is `lgbm_quantiles` trained as the backtest trains it: on what was known when the month began. Every night, yesterday's run is reproduced, training included, and must match by fingerprint: that is the proof the stored file is the one its record describes.

**Where a daily run writes.** Prod's ADS, beside backtests, told apart by mode; only a publication row makes a run "the forecast". Replays of the daily run (steps 3 and 5) write to dev, as replays do.

## Monitoring

Ground truth arrives a day late, so the checks on inputs and outputs are the early warning and accuracy confirms it after. Everything here is a dbt model or a recorded check result, so the time machine can replay it: a past morning's monitoring can be rebuilt as it would have looked.

| When | What | Blocks publication? |
| --- | --- | --- |
| Before publishing | The captures the run reads are fresh; every daylight slot has its inputs, or the level says why not | No: it sets the level |
| Before publishing | Output sanity: not negative, under capacity, low ≤ middle ≤ high, zero at night, no jump against yesterday's forecast that the sky or a capacity release doesn't explain | Yes: the next level answers |
| Before publishing | Inputs inside the range the model was trained on | No: recorded, shown on the health card |
| After actuals land | Error, bias, pinball loss and coverage per day and slot, against each baseline and TEPCO's forecast; price-weighted error | Not applicable |
| After actuals land | Last night's reproduce matched | Not applicable: alerts |
| Daily | Drift of each input against the training window, over 1, 7 and 30 days | No: alerts past a threshold, which a notebook sets from the history |
| Always | Capture freshness (exists); the forecast's 09:30 deadline; failed runs; spend | Alerts |

**Tables,** by the naming agreed in phase 1 (ADS by application; the PRD's `monitoring.*` names predate it):

| Table | One row per | Made by |
| --- | --- | --- |
| `ads_ml_publication_solar` | Publication | The daily run |
| `ads_ml_feature_solar` | Published run × slot: what it read | The daily run |
| `ads_ml_metrics_solar` | Target day × model: accuracy once labelled | dbt |
| `ads_mon_check_results` | Run × check | The daily run and Dagster's checks |
| `ads_mon_drift_solar` | Day × input × window | dbt |
| `ads_mon_health_solar` | Day × model: data fresh, inputs in range, beating the baseline, range calibrated | dbt |
| `ads_dash_*` | Whatever a page shows, shaped for it, every figure already computed | dbt, exported as snapshots |

**Alerts** come from checks and health checks, never from the dashboard. Where they go, beyond healthchecks.io's email, is an open decision.

## The dashboard

Who reads it and what each page shows is in [dashboard.md](../dashboard.md). What this phase settles is how it is built and how it is kept safe.

**It grows with the pipeline.** Step 1 builds its foundation on what phase 1 produces; every later step adds the section that shows what it built. A snapshot holds only the sections that existed on its day, so the app shows a past day with what was there then.

**It is public, with no login, and it can reach nothing else** (agreed 2026-12-04):

1. **Data flows one way.** The pipeline writes each day's snapshot into a bucket used for nothing else. The dashboard has no API, no form and no way to write
2. **The service runs as an account with one right:** reading that bucket. Nothing in BigQuery, no other bucket, no secret
3. **Only that service is open.** The bucket itself stays private; Dagster's and MLflow's UIs stay behind a login
4. **What goes out is chosen.** The export reads only `ads_dash_*` tables, and a test holds each snapshot to the fields it expects
5. **The bill is capped:** the service scales to zero and to one or two small instances at most
6. **A release is looked at before it is public:** it goes to a preview address first and takes the traffic after

**The dashboard formats, it never computes.** Every figure on a page is a column of an `ads_dash_*` table: no arithmetic on snapshot fields, no totals from the rows on screen. A number two pages could show differently is computed once, in SQL, where the time machine can replay it.

**Before its address is shared:** the credits of [ATTRIBUTION.md](../../ATTRIBUTION.md) on the page, beside the figures or one link away, as the sources' terms require (step 0).

## Model release

1. **Train** in prod on the features as they are there, logged where the records are kept
2. **Gate:** the candidate beats the live model in the rolling backtest on pinball loss, and is not clearly worse on any kind of day. "Clearly" gets a number before the first candidate is looked at
3. **Shadow:** it runs each morning beside the live model as its own run, never published, for a fixed number of days
4. **Promote:** a one-line pull request to `deploy/models.yaml`; on merge the pointer moves. A rollback reverts it
5. **Retrain monthly,** by the backtest's own rule, each month's model through the same gate against the one it replaces

The first candidate is the tuned model phase 1 put off. The held-back months were looked at once on 2026-11-20, so it is judged on the days since capture start, which no choice has seen.

**A durable home for training records** is needed for step 7 and is an [open decision](#decisions): MLflow needs a database, and so may Dagster.

## Fault scenarios in this phase

Only what the done checks need; each written up with the [template](../scenarios/README.md), the expected outcome first.

| Scenario | How | Proves |
| --- | --- | --- |
| Late weather, replayed with monitoring | The existing preset, on one replayed day | The monitoring flags it on that day (done check 3) |
| The orchestrator down | Stopped before decision time, on a live morning | The watchdog alerts; the fallback job publishes (done check 4) |
| A bad release | A deliberately weaker model sent to the gate | The gate refuses it (with step 7) |
| State lost | The restore drill | Done check 5 |

## Infrastructure and CI

To be filled in once step 2 decides. Known already:

- **The pipeline runs from the image.** A run records its digest, a reproduce runs its original's image, and the release puts the digest on the pipeline's jobs as it does on capture's. This ends two known issues: a reproduce needing its commit checked out, and a run recording a commit it didn't run
- **New in prod, whatever is chosen:** the daily job and the fallback job with their schedules; a service account that writes the warehouse (today only the owner's own login does); the forecast's health check; the dashboard's service and snapshot bucket
- **Cost:** phase 1 runs at about $1 a month. The budget is ¥12,000. A database is about $10; an always-on worker would be several times that. The spike puts numbers on each option
- **CI:** the daily run's replay joins the e2e world; the dashboard gets its own job (Vitest and browser tests on fixture snapshots)
- **Settled when Dagster leaves the laptop:** `dg dev` for `dagster dev`; the settings file that dbt loads by accident ([known issue](../phase1/progress.md#known-issues)); a slim image for capture

## Decisions

Decisions of the phase as a whole. A step's own decisions and open questions live in its folder.

| Decision | Proposal | State | Needed by step |
| --- | --- | --- | --- |
| The orchestrator | Dagster stays; the question is only where it runs | Agreed 2026-12-04 | 2 |
| The dashboard grows with the pipeline | Its foundation is step 1; each later step ends with its section | Agreed 2026-12-04 | 1 |
| Who can open the dashboard | Everyone, both pages, with no login; it can read only its own snapshots ([The dashboard](#the-dashboard)). On the operator's page, run IDs are shown as text, since their links to Dagster and MLflow open only for the owner | Agreed 2026-12-04 | 1 |
| How a step is worked | A numbered folder per step in this phase's folder, in the shape under [How a step is worked](#how-a-step-is-worked). Commit and pull-request titles stay as they are | Agreed 2026-12-04 | 1 |
| What runs the morning chain | The plain job first; then a daemon per capture window, an always-on worker if that fails | Open: decided by the spike | 2 |
| Where Dagster's and MLflow's state lives | One small Postgres for both, if the spike shows Dagster needs one; otherwise MLflow's alone is weighed against keeping its files in a bucket | Open | 2, 7 |
| How "no forecast in prod without its monitoring" is kept | Forecast and monitoring are both proven on replayed days in dev, then switched on in prod on the same day. Nothing is scheduled in prod before that | Open | 3 |
| What "published" means | A row in an append-only publication table; the forecast is a view over it | Open | 3 |
| The model at the deadline | A stored file named by a pointer; proven nightly by a reproduce that trains again | Open | 3 |
| Monitoring's table names | `ads_mon_*` and `ads_ml_metrics_*`, by phase 1's rule; the PRD's `monitoring.*` renamed | Open | 5 |
| Where alerts go | healthchecks.io's email for now; a phone notification through one of its integrations if email proves too quiet | Open | 6 |
| Imbalance prices in this phase | Last, as step 9: the stand-in ships first, labelled | Open ([dashboard.md](../dashboard.md), Still open) | 9 |
| *How we did*: a view or a page | A view of the bidder's page, until a reader who doesn't bid asks | Open: settled from step 1's mockups | 1 |
| License | Apache-2.0 or MIT | Open | 0 |

## Risks

| Risk | Mitigation |
| --- | --- |
| Hosting Dagster takes longer than planned | The plain job is built first and can carry the deadline alone; Dagster's home can slip without holding the forecast |
| Two runners write the warehouse | The parse refuses a second load of the same file; a publication is a new row, never an update; proven before the fallback job is scheduled |
| A database on the deadline path | The daily job needs none; exports and the restore drill cover the rest |
| Seven green days keep restarting | Each break is logged with its cause; a break caused by a source is a green day if the fallback answered and said so |
| The dashboard takes over the phase | Each step adds one section and no more; mockups settle a screen before it is built; no query backend; anything beyond the brief waits |
| A public page exposes more than intended | One-way snapshots, an account with one right, a test on what a snapshot holds, a cap on instances |
| Monitoring thresholds are guessed | Each is set in a notebook from the replayed history, with the days it would have fired on |
| The phase grows | Anything not in the scope list waits for its phase |
