# JEPX Tokyo Forecast

Day-ahead forecasts of Tokyo-area solar output for the 48 half-hour slots of the next day, built on public data and run on GCP. Each slot gets a low, a middle and a high value. A price forecast for the JEPX Tokyo area is planned on the same foundations and not built yet.

The forecast is the smaller part of the project. Most of it is the machinery that lets a forecast be trusted: every input carries when it became known, and any past forecast can be rebuilt exactly as it was made.

## The problem

A forecast for day D is made at **09:00 JST on D−1**, an hour before the day-ahead market closes. At that moment only some things are known: yesterday's output is still incomplete, the grid operator will revise figures it has already published, and the weather forecast is whichever model run had arrived by then.

Testing a model on history means rebuilding that moment for every past day. The data makes it easy to get wrong: a table of history holds today's corrected values and tells nothing about what was on the page that morning. A model tested on values it could not have had looks better than it is, and nothing fails to say so.

## Every fact carries when it became known

The approach is to record time twice: when something happened, and when we could have known it.

- **`known_at`** is on every value: the moment of the capture that first held it. For history from before capture began, it is the source's own publication rule, chosen to err late.
- **A changed value is a new version**, with its own `known_at`. Nothing is overwritten.
- **Every read says as of when.** Features read their inputs through one macro, `as_of`, which returns the latest version known at the decision time `T`. Nothing in the pipeline reads the clock: `T` is always passed in.

![One slot's value in two versions on a timeline. A forecast made on 29 June reads the first version, 4,210 MW; one made on 12 July reads the correction, 4,165 MW. Without the as-of read, both would read the correction.](docs/assets/as-of.svg)

A backtest for 29 June reads 4,210, as a forecast of that morning would have, though the table now also holds 4,165.

Care is not what keeps this true. Rules run in CI over the compiled SQL and reject a clock read, a read of a versioned table outside the macro, and a layer reading one above it.

## The time machine

Because inputs are read as of `T` and nothing is overwritten, a past forecast can be made again:

| Mode | Runs with | Answers |
| --- | --- | --- |
| Reproduce | The code and model of the original run | Was anything overwritten? The result must match the original exactly |
| What-if | Today's code, or a candidate's | What would this model have said then? A backtest is a what-if over many days |

Every run records its `T`, its code, its model and a fingerprint of what it read and wrote, so two runs are compared by fingerprint, not by eye.

**Fidelity.** A rebuilt morning is only as true as its `known_at` values. Each run states, per input, whether what it read was captured at the time (exact), is history dated by a rule (approximate), or did not arrive by the decision time (missing), and every score says which it rests on.

## From source to forecast

![The stages from capture to recorded runs. Capture and the raw files cannot be fetched again; the warehouse layers, the model and the runs can be rebuilt from the raw files. The time machine puts any past decision time in at the features.](docs/assets/pipeline.svg)

| Stage | What it does | Why it is separate |
| --- | --- | --- |
| Capture | One scheduled job per source stores the files as received, each with the time it was fetched | A missed capture is lost for good, so capture depends on nothing else and alerts when it fails |
| Raw files | Never modified or deleted | Everything after this point can be rebuilt from them |
| ODS | The files as tables, append-only: the format changes, never the meaning | A parser can be fixed and run again over every file |
| DWD | Versions, `known_at`, units and slot times | The one place where time is decided |
| DWS | Features per decision time and slot, read through `as_of` | A backtest over the whole history is one query, not a loop over days |
| Model | Gradient-boosted quantile models for the low, middle and high value, set against simple baselines | A model earns its place by beating the strongest baseline on a recorded backtest |

Capture runs outside the orchestrator, as plain Cloud Run jobs. Everything that can be rebuilt runs as a Dagster asset graph over dbt models in BigQuery, started by the arrival of new files.

**Explore, then build.** A new source or feature starts as a notebook in [notebooks/](notebooks/) that asks one question of the real data and writes down what was assumed, what was found and what follows. The findings then become pipeline code with tests, and the notebook stays as the record of why.

## What keeps it honest

- **Replaying the same morning twice gives identical output**, checked by fingerprint.
- **Planted rows from the future change nothing:** rows with a `known_at` after `T` and absurd values are added, and a replay at `T` must come out the same.
- **A reproduce of a run matches the run.**
- **A table built incrementally equals the same table built from empty.**
- **A new test is first seen to fail**, with the logic it guards removed.

Two faults were planted on purpose, each with its expected outcome written before it ran: a [lookahead leak](docs/scenarios/F2-lookahead-leak.md), to see what one would have looked like in a backtest and what stands in its way, and [late weather](docs/scenarios/F1-late-weather.md), where the pipeline must still forecast and say what the forecast was made from.

## What is built

| | |
| --- | --- |
| Running | Daily capture of ten sources since mid-November 2026; the warehouse and the solar forecast's features, rebuilt on their own when captures arrive; the time machine; backtests of the solar model against its baselines and the grid operator's own forecast |
| Not built yet | A forecast published every morning, monitoring and release gates, the dashboard, the price forecast |
| Known limits | The orchestrator runs on one laptop, so the warehouse is as fresh as its last run, though capture does not depend on it. Most of the history is dated by rule, not captured, and scores say so |

## Repository layout

| Path | What lives there |
| --- | --- |
| [jtf/](jtf/) | The `jtf` Python package: all logic outside SQL, the Dagster definitions, the CLI, and its unit tests |
| [warehouse/dbt/](warehouse/dbt/) | dbt-bigquery project: ODS → DWD → DWS → ADS, with DIM beside them for what never changes; its dbt tests and SQL rules |
| [e2e_tests/](e2e_tests/) | Only what crosses components: the time machine and one day end to end |
| [notebooks/](notebooks/) | Exploration, one question a notebook, kept as the record of why |
| [deploy/](deploy/) | Everything GCP-specific: the settings contract, Terraform, Dagster's settings |
| [.github/workflows/](.github/workflows/) | CI and the release of the capture image |
| [dashboard/](dashboard/) | Reserved for the dashboard; not built yet |
| [docs/](docs/) | The design ([prd.md](docs/prd.md)), the phase plan, how a change travels, the scenario write-ups, and what the dashboard will show ([dashboard.md](docs/dashboard.md)) |

Each component owns its code and its tests. `e2e_tests` covers only the guarantees that need several components together.

## Working on it

[docs/workflow.md](docs/workflow.md) is how a change travels, from a notebook to the running pipeline: where to work, how a change is proven, how it is released and what to check after. It is the standard for everyone, people and agents alike. Where the project stands today is in [docs/phase1/progress.md](docs/phase1/progress.md).
