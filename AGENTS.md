# jepx-tokyo-forecast

Day-ahead forecasts of Tokyo-area solar output and JEPX prices from public data, on GCP. Point-in-time correctness and the time machine are the core. Design: [docs/prd.md](docs/prd.md); the current phase's plan: [docs/phase2/README.md](docs/phase2/README.md), a draft whose steps are each worked in a folder of their own; phase 1's: [docs/phase1/README.md](docs/phase1/README.md).

**Picking up the work:** read [docs/phase2/progress.md](docs/phase2/progress.md) first. It says where things stand, what comes next and what is waiting on whom, with dates. Update it at the end of every working session. What runs where, the known issues, the lessons and the how-to are still in [phase 1's progress doc](docs/phase1/progress.md).

## How work is done here

- **How a change travels is [docs/workflow.md](docs/workflow.md)**, the standard for everyone, people and agents. This file adds what agents need; where the two differ, follow the workflow doc and say so
- **Explore, then build.** A new source or layout is explored in a numbered notebook in `notebooks/` first, with Step / Observed / Source / Learned → design commentary, every claim about a source linked and quoted (translated from Japanese), and a discrepancies section. Commentary is written after reading the outputs. Steps stay in the order they were taken, an attempt that misled included and run: the notebook is read to follow how the answer was reached. A notebook is a research note: it ends with **What this exploration made known** (a *We assumed / We found / So* table) and, where there is any, **Still open**. It never asks for decisions; a disagreement with a "So" is talked through, the notebook rewritten, and the PRD and plan updated to match. The findings are then translated into production code; the notebook stays as the record of why
- **Exploration graduates into the pipeline; it is never rewritten.** Facts and time (DWD, `known_at`, `as_of`) come first, with tests; then a walking skeleton runs end to end with the simplest content; from notebook 05 on, notebooks read the dbt models through `as_of`, and a feature that earns its place becomes a DWS model. No feature logic in pandas. See the plan's [Order of work](docs/phase1/README.md#order-of-work) and [From exploration to production](docs/phase1/README.md#from-exploration-to-production)
- **Parser before orchestrator.** A parser is proven on every raw file with `jtf parse`, then added to Dagster by listing its table in `ORCHESTRATED` (`jtf/src/jtf/orchestration/ods.py`)
- **Capture runs outside Dagster** (one Cloud Run job per source); everything that can be rebuilt from raw files runs in Dagster. Assets are thin wrappers over `jtf` functions
- **The main checkout is Dagster's deployment: work in worktrees, and bring it up to `main` only with `make dagster-update`.** Dagster reads its asset graph at a reload but dbt's SQL at every run, so any change to the tree without a reload runs new SQL on the old graph; the command stops the sensors, waits for running runs, pulls and reloads. After a merge that changes models, check in the data that they were rebuilt
- **Raw files are never modified. ODS is append-only and changes the format, never the meaning**; versions, `known_at`, units and slot times are DWD's job (dbt)
- **Tests are owned per component:** `jtf/tests` for Python (offline, fixtures cut from real raw files), dbt tests in `warehouse/dbt`, `e2e_tests` only for guarantees across components
- **Nothing account-specific in code:** settings are environment variables named in `deploy/contract/settings.example.env`; local values live in a gitignored `.env` and `terraform.tfvars`
- The repo is public: docs stay neutral, with no mention of why the project was started
- When working with arrays or dataframes, try to not use for loop and use built-in cell operations instead. It is often easier to read and better perform.
- **Every BigQuery call names the project:** `bq --project_id="$JTF_BIGQUERY_PROJECT" …`, `bigquery.Client(project=…, location=…)`. Without it, `bq` runs and bills in gcloud's default project, even when every table name is fully qualified, and that project's job history won't show dbt's jobs
- **A check's query returns its answer**, a count or the failing rows, not a listing to read: tools cut output without saying so (`bq` shows 100 rows)
- **An incremental model must equal a full build.** Rebuild it from empty and compare it with a `--full-refresh` build, row for row. Read its cost from BigQuery's job history: dbt reports only the final merge, not the read before it

## Before every commit

- **Run `make lint` and `make test` yourself, whatever the change touches**, notebooks and docs included. CI runs only on the paths its filter lists, and a notebook once reached `main` failing ruff because of that
- **Units and names come from the plan, not from the source.** Before writing a model, read the plan's paragraph for its layer and follow it: DWD gives power in MW and slots by their start in JST, whatever unit the source file uses
- **A sum that is compared, versioned or tested for equality must be exact:** `NUMERIC`, or terms added in a fixed order. BigQuery's float `SUM` changes with the order of addition. That breaks the time machine's determinism, and makes an unchanged value look like a correction
- **A new test must be seen to fail.** Remove the logic it guards, run it, watch it fail, then restore the logic. A test that can't fail proves nothing
- **A test that something had no effect must also show it happened:** that the planted rows reached the table, that the late file was loaded. Otherwise a pass can mean the input never arrived

## Pull requests

- **A pull request explains itself.** Its title and description name things by what they are, never by our labels for them (F6, step 5, Q2, piece 3): write "the check that no label is missing", and link a doc only for depth. A reader shouldn't have to open another document to know what changed and why

## Commands

`make setup`, `make test`, `make lint`, `make dagster`. Parse by hand: `set -a; . ./.env; set +a; uv run jtf parse --source S --from YYYY-MM-DD`. More in [docs/phase1/progress.md](docs/phase1/progress.md#how-to).
