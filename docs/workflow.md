# How a change travels

The standard for everyone who changes this repository, people and agents alike: where to work, how a change is proven, how it reaches the running pipeline, and what to check after. The detail lives in each component's README, linked from here. Each stage is marked:
- **settled**: done many times;
- **new**: it works but may still change;
- **not yet**: not practised; the [plan](phase1/README.md) or the [PRD](prd.md) holds the target, not a standard.

## Where you work

- **In a git worktree, on a branch.** The main checkout is Dagster's deployment: Dagster reads its asset graph at a reload but dbt's SQL at every run, so any change to that tree without a reload runs new SQL on the old graph. Bring it up to `main` only with `make dagster-update` (below)
- **With settings of your own** (new)**.** Prod owns every asset the project produces: the raw files, the warehouse, every recorded run, the trained models' files. Dev is where a change is built and tried, and holds nothing that is kept. Two gitignored files in the main checkout, their names in [settings.example.env](../deploy/contract/settings.example.env); nothing account-specific goes in code. `.env` is the main checkout's: Dagster on `main`, writing the warehouse that is kept. `.env.dev` is every worktree's: the dev project and a dataset prefix of your own, with the raw bucket and the kept warehouse read-only. `make` reads `.env.dev` from a worktree (`.env` until it exists), and the file wins over anything the shell already exports; `make where` says where a build would land
- **The kept warehouse is written only by code that went through a pull request** (new)**:** where the settings say `JTF_ENV=prod`, `make dagster`, `make dbt` and `jtf parse` refuse anything but a checkout of `main` with nothing uncommitted. Nothing is rebuilt or backfilled there from a branch
- **Dagster need not run all the time** (new)**:** the captures run without it. Started after days off, it parses every day with unparsed files, up to six weeks back, and the models rebuild from there
- **One Dagster at a time, and no `jtf parse` while it runs:** a parse appends without a lock, so two would load the same file twice

## A new source (settled)

1. **Explore it in a numbered notebook** ([notebooks](../notebooks/README.md)): probe the live source and its history. Commentary in Step / Observed / Source / Learned form, written after reading the outputs, every claim about the source linked and quoted (translated from Japanese). Steps stay in the order they were taken, an attempt that misled included and run, so the way to the answer can be followed. It ends with *What this exploration made known* (We assumed / We found / So) and *Still open*. A notebook never asks for decisions: a disagreement with a "So" is talked through, the notebook rewritten, and the PRD and plan updated to match
2. **Capture it:** a `Source` in [ingest](../jtf/src/jtf/ingest/README.md), with offline tests; a job and its schedule in `capture_sources` ([forecast_env](../deploy/terraform/modules/forecast_env/variables.tf)). Its health check `jtf-<source>` is created by the first ping: then set its cron and grace on healthchecks.io. History comes in as one-off executions of the job with `--initial`; a source that rewrites past files also gets a monthly re-capture
3. **Release the capture** (new): the merge starts `release.yml`, which waits for the owner's approval, then builds the image, tries it on one job, puts it on the rest and moves the registry's tag `prod` ([workflows](../.github/workflows/README.md#the-release)). A new job or a changed schedule is Terraform's: `terraform plan` and `apply` in prod, which reads the image from that tag. Then read the new source's first run in its log: capture runs in prod, so a bad image misses a day that can't be fetched again for some sources

## A parser (settled)

1. One parser per file layout ([parse](../jtf/src/jtf/parse/README.md)): it changes the format, never the meaning. Offline tests on fixtures cut from real raw files
2. **Prove it on every raw file** of its source with `jtf parse` into dev ODS, with Dagster stopped
3. **Then orchestrate it** by listing its table in `ORCHESTRATED` ([ods.py](../jtf/src/jtf/orchestration/ods.py)). Changing what a parser writes bumps its `VERSION`: the new rows are appended under it, and ODS is never updated. Each load records its files' fingerprints, and the asset's `rows_as_loaded` check fails if a file's rows change afterwards

## A warehouse model (settled)

Read the plan's paragraph for the layer first: units and names come from the plan, not from the source. Write exploratory SQL the way dbt will run it, so a finding moves into a model without a rewrite.

- **DWD** ([dwd](../warehouse/dbt/models/dwd/README.md)): power in MW, slots by their start in JST, every version with `known_at`, `known_until` and `basis`. `known_at` is proven by unit tests: a late backfill, capture start, the same value seen again, a correction, a re-parse. It is also checked on real data after every load: a `rule` version before its source's capture start, and never dated after the fetch that first held it; a `captured` version never known before the fetch that held it; no `known_at` after the sources' newest fetch
- **DWS** ([dws](../warehouse/dbt/models/dws/README.md)): versioned DWD only through `as_of`, DIM directly. A feature earns its place in a notebook first (from 08 on, reading the models through `as_of`); then its logic lives only in dbt, never in pandas. Features are append-only: changing what one means adds a column
- **Any model:** a sum that is compared or versioned is exact (`NUMERIC`, or terms in a fixed order). An incremental model equals a full build, row for row, and its cost is read from BigQuery's job history. Every BigQuery call names the project
- **Try it before the pull request** (new)**:** `make sql MODEL=<model>` prints the model as it will run, every table name and variable resolved. `make try MODELS="<model> <model>"` builds and tests the changed models on real data in datasets of your own, reading every other model from the kept warehouse; it refuses when your settings write where main does
- **The rules** ([rules](../warehouse/dbt/rules/README.md)): layers read only downward, DWS reads versioned DWD through `as_of`, and nothing reads the clock. `make test` runs what needs no BigQuery, `make rules` runs all of them, and CI runs them on every pull request that touches the warehouse

## Models and ADS (not yet)

Labels and outcomes are dbt models and predictions are appended by `jtf.ml` under a run ID ([ads](../warehouse/dbt/models/ads/README.md), [ml](../jtf/src/jtf/ml/README.md)); so far there is one model, the persistence baseline. Training, model versions and their release are step 7's to settle.

## A step of a phase (new)

From phase 2 on, each step of a phase's plan is worked in a folder of its own, `docs/phase<N>/NN-name/` ([the loop in full](phase2/README.md#how-a-step-is-worked)):

1. Its `README.md` is written as *Proposed*: goal, success criteria that say how each is checked, out of scope, numbered decisions, open questions each with a default. Research is a numbered notebook, as for a new source
2. The questions that block building are settled, and it is *Approved*
3. `changes.md` says what the code is before and what it will be after, with the tests by file. While building, what was built differently goes under its *Departures*; the plan is not rewritten to match
4. It is *Built* when it is live, the departures are recorded and the docs that describe today are true again

## A screen (new)

- **A mockup first:** a throwaway prototype on fixture snapshots, captured at phone and desktop sizes on one board in the step's `mockups/`, today beside after. The design is settled from the board; the prototype is never committed
- **No explainer copy:** a page holds labels, units, legends and a state's reason. A chart that needs a sentence to be read is changed, not captioned
- **The dashboard formats, it never computes:** every figure on a page is a column of an `ads_dash_*` table, exported in the day's snapshot
- **It can read only its snapshots:** nothing is added to the service's account, and a new field reaches a snapshot only by being listed in the export's test
- **A release is looked at on its preview address** before it takes the public's traffic; captures of the built screen go beside its mockup

## Before every commit (settled)

- **`make lint` and `make test`, whatever the change touches**, notebooks and docs included: CI runs only on the paths its filter lists. Add `make rules` when the warehouse changes
- **A new test must be seen to fail:** remove the logic it guards, run it, watch it fail, then restore the logic. A test that can't fail proves nothing
- **A test that something had no effect must also show it happened:** that the planted rows reached the table, that the late file was loaded. Otherwise a pass can mean the input never arrived

## Release (new)

1. **A pull request:** `main` takes changes only through one. Its title and description name things by what they are, never by our labels for them (F6, step 5): a reader shouldn't have to open another document to know what changed and why. CI runs the `jtf` job (ruff, unit tests, Dagster's definitions) and, for the warehouse, the `warehouse` job (unit tests, an empty build and the rules, in datasets of its own that read no real data), and the `e2e` job (the time machine's guarantees on a world of real raw files, [e2e_tests](../e2e_tests/README.md)) ([workflows](../.github/workflows/README.md))
2. **After the merge, in the main checkout: `make dagster-update`.** It stops the sensors, waits for running runs, pulls, makes the tables Python writes as the new code has them (`jtf warehouse ensure`: a table or a column is never added by hand), reloads the code location and starts the sensors again. With nothing to pull it still reloads, so run it too after a pull by hand: Dagster keeps running the code it loaded until a reload. If dependencies changed it refuses: stop `make dagster`, then `git pull`, `make setup` and `make dagster`
3. **Check after, in the data:**
   - A changed model rebuilds only when one of its inputs updates, so materialize it and what reads it in the UI (not a run's assets, `ads/ads_ml_prediction_solar` and `ml/solar_backtest_metrics`: materializing them makes a model run, not a rebuild), then look at its rows, not only its checks: a table that is consistently behind passes every check of it agreeing with itself
   - A new asset or check shows in the UI
   - A change to the daily chain is confirmed by the next morning's run: captures at 08:45, one ODS run, one run of the models, every check green
4. **Dagster in prod, backfills after a release, rollback** (not yet): Dagster runs on one laptop until the pipeline runs autonomously, which is [phase 2](phase2/README.md)'s aim. The PRD's [development and release workflow](prd.md#development-and-release-workflow) holds the target

## When something fails (settled)

- **A capture failed or is late:** its health check says so. Run the job again (`gcloud run jobs execute`); a capture seen again adds no version, so a rerun is safe
- **A parser refused a file:** the manifest records it as `failed` with the reason, and its partition fails by name. The layout changed, so it needs a new parser version, proven on every raw file
- **`rows_as_loaded` failed:** a file's rows in ODS changed after their load, or were loaded twice. Find what wrote them in BigQuery's job history before rebuilding anything from them. BigQuery keeps seven days of a table's history to restore from, and the raw files can always be parsed again
- **A check failed:** find why before rebuilding. Everything above ODS can be rebuilt, so the data is never lost, only wrong for a while. Record what happened and what fixed it in the [progress log](phase1/progress.md#log)

## Keeping this page

It changes when a step's command or order changes. Incidents go to the progress log and its lessons, and reach this page only when they change what someone does at a step. A stage marked *not yet* becomes a standard once it has been done.
