# The dashboard

What the dashboard is for, who reads it and what each page shows. It is built in phase 2, with the daily forecast it displays; this is the brief its plan starts from. Agreed in discussion on 2026-11-19 and 2026-11-30. How it is served (a React app over daily snapshots) is in the [PRD](prd.md#monitoring-release-gates-and-ai-triage) and [dashboard/](../dashboard/README.md).

## Why it matters

The dashboard is the project's front door. Everything else here has to be explained: point-in-time data, the time machine, fidelity. A page showing tomorrow's forecast, what it is worth and whether the system behind it is healthy needs no explanation. Someone who opens it should understand what was built before reading a line of documentation.

That sets its standard. It is not a monitoring panel added at the end; it is the product's face, and each page answers one reader's question at a glance.

## Two audiences

| Audience | Their question | Page |
| --- | --- | --- |
| The people who submit the bid | What do I sell tomorrow, and how far can I trust it? Is the forecast earning its keep? | **The bidder's page**, in two views: *Tomorrow* and *How we did* |
| The people who operate the system, and the data scientists who improve it | Is the system healthy? Why was that day bad? Is the new model better? | **The operator's page** |

The split follows a pattern from recommender systems in production. The business readers see the outcome in their own terms, set against what they would have had without the model, and no model metrics; the team that runs the model keeps those on a page of its own.

Picture the first audience as a small aggregator holding a solar portfolio shaped like the Tokyo area's. Each morning before the 10:00 auction it sells tomorrow's forecast output, and whatever it delivers above or below that is settled at the imbalance price.

## The bidder's page

### Tomorrow

Opened every morning. It is about a decision.

```
TOMORROW · Fri 21 Nov · Tokyo-area solar          forecast 09:12 ✓ before the 10:00 auction
┌────────────────────────────────────────────────────────────────────────┐
│ Mixed sky expected · range wider than usual · no curtailment expected │
│ Running on: main model (normal)      fallback: no                     │
└────────────────────────────────────────────────────────────────────────┘
 MW │            ▓▓▓▓                ▓ middle forecast
    │        ░░▓▓    ▓▓░░            ░ low to high range
    │      ░▓            ▓░          ─ yesterday's actual   · seven-day mean
    │___░▓____________________▓░___
      06    09    12    15    18
 Energy tomorrow   … MWh      range … – … MWh
 Money at risk     ¥ …        (range width × expected price, per slot)
```

- **The headline is a sentence, not a score:** what kind of day is expected and how wide the range is compared with usual.
- **Whether it is on time and running normally comes next.** If the weather input failed and the forecast fell back to the seven-day mean, the reader must see that before bidding, on the forecast itself.
- **Money at risk** turns the range into yen, the unit a bidder thinks in.

### How we did

Looks back. It answers whether the forecast is worth having.

```
HOW WE DID · last 30 days                settled to 31 Oct · provisional after that
 Imbalance cost (¥ per MW of capacity)   ours …   seven-day mean …   TEPCO's forecast …
                                         saved vs mean …   saved vs TEPCO …
 Range held: 26 of 30 days               Forecast on time: 30 of 30 days
 [daily bars: our cost against the baseline's]
 Where the money went:   clear │ mixed │ cloudy │ curtailed      (by season too)
 Costliest days:  12 Nov · cloudy, rain front came in early · ¥ …
```

- **The baselines are the comparison:** the seven-day mean and the grid operator's own next-day forecast, each scored on the same days.
- **Where the money went** splits the cost by kind of day. The expectation to test: clear days cost little whichever forecast is used, and mixed days are where a model earns its place.
- **Money is shown per MW of capacity,** so nothing depends on an invented portfolio size.

Two model measures belong here, though model metrics otherwise stay off this page: **how often the range held**, because the bidder uses the range directly, and **whether the forecast was on time**. Both are part of the product.

## The operator's page

For running the system and improving the model. Internals are welcome here: run IDs, code versions, fidelity.

| Section | Shows |
| --- | --- |
| This morning | Did today's forecast publish, when, at which fallback level and why |
| Captures | Each source's freshness, and any capture that failed or was missed |
| Checks | Which data tests failed, on which table and day |
| Model health | One card per model: data fresh, inputs in range, beating the baseline, range calibrated |
| Accuracy over time | Error, bias and coverage against the baselines; a slot-by-slot error heatmap |
| Drift | The inputs' distributions against the training window |
| Shadow | A candidate model beside the live one, on the same days |

It links out instead of rebuilding: to Dagster for runs and lineage, and to MLflow for a training. Alerts do not come from it; they come from checks.

## What makes this different from a product dashboard

1. **No control group is needed.** A recommender changes what users do, so some users must be held back to measure it. A small seller's forecast changes neither the weather nor the price, so every forecast, ours and each baseline, is scored on the same days. The condition is that the baselines too were made only from what was known at 09:00, which is what the time machine guarantees.
2. **The result arrives late and can change.** A day's actuals are complete the next day, the grid operator revises published values without notice, and imbalance prices are published monthly and corrected. So each figure says **provisional** or **settled**, and the daily snapshots let any past day be shown as it looked then.
3. **A miss costs by its direction, not only its size.** Against a perfect forecast a slot costs `(actual − sold) × (spot − imbalance price)`. Selling too much is expensive when the grid is short; selling too little can even pay. `|error| × price` is only a stand-in.

## What it needs

| Need | State |
| --- | --- |
| A forecast every morning, with its fallback level | Phase 2: the daily run in prod. The fallback and its mark on each prediction exist |
| The low, middle and high values; outcomes scored against actuals | Built (`ads_ml_prediction_solar`, `ads_ml_outcome_solar`) |
| The baselines and the comparison with TEPCO's forecast | Built, in backtests |
| Results by kind of day | Built (`ads_ml_day_solar`) |
| Price-weighted error, the stand-in for cost | Built |
| Imbalance prices, for the true cost | Not captured: a new source, with corrections to version |
| The dashboard's own tables (`ads_dash_*`) and the daily snapshots | Phase 2 |
| Tomorrow's price curve on the bidder's page | Phase 3, with the price model |

Until imbalance prices are in, the yen figures come from the price-weighted stand-in and are labelled as such.

## Still open

- Whether *How we did* is a view of the bidder's page or a page of its own, for a reader who manages but doesn't bid.

Settled since this brief was written, in [phase 2's plan](phase2/README.md#the-dashboard) and [its first step](phase2/01-dashboard-foundation/README.md):

- **Who can open it:** everyone, both pages, with no login; the dashboard can read nothing but its own snapshots.
- **It is built a section at a time,** with each step of the pipeline, its foundation first.
- **How the screens look** is settled on each step's mockup board, and differs from the sketches above where a board decided otherwise: no explanatory copy on the page, a day drawn as half-hour blocks, and no figure in yen until imbalance prices have been examined in a notebook.
