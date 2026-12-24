# Phase 2 progress

**Updated 2026-12-24. The plan is a draft, not agreed. TEPCO refuses the capture jobs since 20 December: see [Capture](#capture-tepco-refuses-the-jobs).** Where the work stands, what comes next, and what is waiting on whom. Start here when picking the work back up; update it at the end of every working session. The plan is in [README.md](README.md). Phase 1's record, with what runs where, the known issues, the lessons and the how-to, stays in [its progress doc](../phase1/progress.md).

## Where things stand

| Step | Status |
| --- | --- |
| The plan | **Drafted on 2026-12-04**, merged as a draft on 2026-12-05. Agreed so far: Dagster stays; the dashboard is public and grows with every step, its foundation first; how a step is worked. Still open: the decisions marked so in its [Decisions](README.md#decisions) |
| 0. Phase 1's follow-ups | Data terms read on 2026-12-23, with the credits in [ATTRIBUTION.md](../../ATTRIBUTION.md). Due now: the weather models' real delay (a notebook) and the healthchecks.io settings |
| 1. [The dashboard's foundation](01-dashboard-foundation/README.md) | **Approved on 2026-12-05.** The screens were settled from the [mockup board](01-dashboard-foundation/mockups/board.png) in a day of review with the owner: cards coloured only by state, a day as half-hour blocks, no yen, no explainer copy, the daily chart as one bar a day; serving and release as proposed (17 decisions in its README). Its [changes doc](01-dashboard-foundation/changes.md) is written, for the owner to read; then the build, in five pull requests |
| 2 to 9 | Not started |
| 10. [An address TEPCO accepts for the capture jobs](10-tepco-capture-address/README.md) | **Proposed on 2026-12-24,** not in the plan before: the TEPCO jobs behind one reserved address, the lost captures recorded, the warehouse caught up. A test on 24 December showed that TEPCO answers an address of Google's that is not one of Cloud Run's shared ones |

## Capture: TEPCO refuses the jobs

**Since 20 December 2026, 08:45 JST, `tepco.co.jp` answers the seven TEPCO capture jobs with `403 Forbidden`;** since 20 December, 22:00, every fetch. JEPX, the capacity site and Open-Meteo are unaffected.

- **The cause is the address the request comes from.** On 23 December the same code with the same user agent stored every file from the laptop, minutes after the jobs were refused. On the first day a retry inside one execution sometimes got through, as it would if some of Cloud Run's shared outbound addresses were refused at first and all of them from the 21st. The jobs have no network settings of their own. TEPCO's terms say nothing of automated access ([ATTRIBUTION.md](../../ATTRIBUTION.md)), so the block is not explained by them
- **An address of Google's that is not shared is answered.** On 24 December a throwaway VM in the dev project, in Tokyo with an address of its own, got 200 from both TEPCO hosts with the jobs' user agent, minutes after the 08:45 jobs were refused. The fix proposed from it: [the step's folder](10-tepco-capture-address/README.md)
- **Until it is fixed, the TEPCO sources are captured by hand** from the laptop, with `jtf fetch --source <source>` after the job's own run has failed: at 08:45 the five morning sources, at 19:00 and 22:00 the two next-day ones. Done so at every scheduled time since 23 December 08:45, by check-ins set a day ahead in the working session, which need the laptop awake and that session alive Such a capture has `image_digest: null` in its sidecar and sends no ping, so healthchecks.io stays red while the jobs are broken
- **The warehouse does not hold these days yet:** Dagster has been off since 19 December, and prod stops at the capture of 18 December, 22:00. The catch-up will meet the gaps, which have to be recorded in `dim_missed_captures` first, as the weather capture of 23 November was

What the raw bucket lacks, by the day of the fetch (JST):

| Source | Missing |
| --- | --- |
| `tepco_area_forecast` | 20, 21, 22 December |
| `tepco_area_bg_plan`, `tepco_area_actuals_today` | 21, 22 December |
| `tepco_demand_outlook` | 21, 22 December: the outlook file of each day. Its monthly archives came back whole on the 23rd |
| `tepco_area_forecast_next_day` | 20 December 19:00; 21 and 22 December, both times. The file of the 22nd, for target day 23 December, was still published on the morning of the 23rd and was captured then, known from 08:49 that day |
| `tepco_area_bg_plan_next_day` | 20 December 22:00; 21 and 22 December, both times. The file for target day 23 December was captured the same way |
| `tepco_actuals` | 20, 21, 22 December as fetches; no value is lost, the month's file of the 23rd holds those days |

These files are replaced every day, and no archive of them is known (for the next-day forecast, [notebook 12](../../notebooks/12_tepco_forecast_as_yardstick.ipynb) found none), so the missing versions can't be fetched again.

## Next

1. **The catch-up, from [step 10](10-tepco-capture-address/README.md):** the missed captures recorded in `dim_missed_captures`, `make dagster-update`, Dagster started, the models checked as rebuilt. To be briefed first
2. Step 1: the owner reads [changes.md](01-dashboard-foundation/changes.md); then the first pull request of the build, the capture schedule's seed and the five `ads_dash_*` tables. Its public address is now also what the message to TEPCO waits for, and the reserved address after it (agreed 2026-12-24); the TEPCO sources are captured from the laptop until then, at 08:45, 19:00 and 22:00
3. A notebook on imbalance prices: what a miss cost in the backtest months, whether the forecast still beats the rule in yen, how late and how often the prices change. Yen returns to the page only after it. To be briefed first
4. The plan's remaining open decisions, the first being how the rule "no forecast in prod without its monitoring" is kept
5. The plan's status line changes from draft once its open decisions are settled
6. Step 0's notebook on the weather models' delay

## Waiting on you

- [Step 10's README](10-tepco-capture-address/README.md), proposed: say where it is wrong. Its Q4 (enabling the Compute Engine API in prod) blocks the network; its Q8 (whether the network waits for the message to TEPCO) takes its default, that it waits, unless you say otherwise
- The message to TEPCO, once the dashboard is public: yours to send
- Dev's `default` network, made when the Compute Engine API was enabled for the test: kept or deleted, on your word
- Step 1's changes doc: say where it is wrong before the build starts
- The plan's open decisions
- healthchecks.io: cron `40 9 1 * *`, Asia/Tokyo, 30 minutes' grace for `jtf-tepco-demand-outlook-recapture`; check that `jtf-tepco-actuals-recapture` resumed on 1 December and that `jtf-meti-fit-capacity` has its cron (`45 8 * * *`, 15 minutes)
- Dev's old tables: dropped on your word; the date agreed, 2026-12-13, has passed
- The sources' rules on links: TEPCO asks to be told before a link to its site is set, and JEPX declines links to pages other than its top page. The notebooks and docs link to both as citations. To decide: leave them, tell TEPCO, or cite without links
- The license: Apache-2.0 or MIT

## Log

| When (JST) | What |
| --- | --- |
| 2026-12-04 | Picked up after phase 1's close. Checked first: Dagster running on `main`, the morning's captures parsed into prod. Agreed: Dagster stays the orchestrator, and phase 1's follow-ups become the plan's step 0. The plan drafted from the PRD's phase-2 row, the dashboard's brief and what phase 1's progress doc said the plan has to place. Found while drafting: no LICENSE file and no attribution section yet; the 10:00 gate closure still unconfirmed in JEPX's own guide; the PRD's hosting section still describes the dropped VM |
| 2026-12-04, later | Agreed with the owner: the dashboard is built iteratively, a section with every step, so its foundation became step 1 and the separate dashboard step went; it is public with no login, kept safe by one-way snapshots and an account with one right; each step is worked in a numbered folder with a status, numbered decisions, open questions with defaults, mockups before a screen is built and a record of departures, a loop taken from the owner's practice on another project, without its commit conventions. The plan rewritten to match, step 1's folder written as Proposed, and the wording of the aim made the same across the PRD, phase 1's docs and the workflow doc: the pipeline runs autonomously |
| 2026-12-05 | Step 1's mockups. Looked first at what exists in public: Solar Forecast Arbiter's evaluation reports for *How we did*, Open Climate Fix's forecast dashboard and the grid operators' pages for *Tomorrow*, status pages for *Captures*, and the research on showing a range (readers collapse a range to its middle, so the page leads with a sentence). Agreed: MUI under a theme of its own, charts drawn with a lower-level library, the owner's palette. A throwaway prototype on fixtures cut from prod, read-only, captured at phone and desktop sizes; the board and its captures are in the step's `mockups/`. The colours for series and status were checked for colour-blind separation and contrast: two series hues outside the palette were needed |
| 2026-12-05, later | Step 1's screens reviewed with the owner on the board, published privately so it could be read on a phone, and redrawn nine times. Settled: no decoration on cards, colour for state only; the day as blocks per half hour, from low to high, with the forecast and the actual as bars and no lines; the rule's comparison as a row of small bars; no explainer copy, with the one unavoidable term defined in a tooltip; the daily chart as one bar a day. Found by the owner's question: the yen figure on the first board, miss × spot price, is the value of energy mis-sold and not a cost, and nothing beyond the price-weighted percentage had ever been examined; the page shows megawatts and share of capacity until a notebook on imbalance prices says what a miss cost. The step is Approved with 17 decisions. The prototype and its fixtures are outside the repository, in the session's scratch folder, and may not survive it |
| 2026-12-05, night | The plan and step 1's docs committed and opened as pull request #59, with step 1's changes doc. The owner's rule for `AGENTS.md`, applied to it: general working instructions only, nothing about one phase and no link that goes stale; a doc is named there only to say how it is kept up to date. Its links to phase 1's and phase 2's docs are gone: it now says each phase has a plan and a progress doc, to start from the newest progress doc, and to keep the docs that describe today true in the same pull request |
| 2026-12-23 | Picked up after eighteen days. Found on the first check: Dagster off since 19 December, prod at the capture of 18 December, and all seven TEPCO capture jobs refused with 403 since 20 December ([Capture](#capture-tepco-refuses-the-jobs)). The 08:45 run was watched to fail again, then the five morning sources were captured from the laptop (9 files), and the two next-day files, which still held the publication of the evening before. The same code and user agent passing from the laptop puts the cause at the jobs' address. The terms of all four sources read, since a block might have been a rule: none mentions automated access, TEPCO allows reuse without an application only for personal, non-commercial use and with its copyright notice, JEPX and the capacity site ask for the source, Open-Meteo for CC BY's credit. Written into `ATTRIBUTION.md` at the root, linked from the notebooks' and the tests' READMEs; the README, which describes the design, is left as it is. Not done: the fix for the jobs, and the catch-up |
| 2026-12-24 | The hand capture held: the 19:00 and 22:00 next-day files of the 23rd and the five morning sources of the 24th, each after the job's own run was refused again. Whether a fixed address would help was tested before anything was built: a throwaway VM in the dev project, in Tokyo with an address of its own, was answered 200 by both TEPCO hosts with the jobs' user agent. So the refusal covers Cloud Run's shared addresses and not Google's as a whole. The test needed the Compute Engine API, off in dev until then; enabling it made a default service account with the editor role, removed the same hour, and a default network, left. The VM ran two minutes without a service account and is deleted. The fix written up as a step of its own, Proposed: the nine TEPCO jobs behind one reserved address, about $4 a month, proven on one job in prod first since dev has no capture jobs. Read on the way: Google's pages on a static outbound address for Cloud Run, which warn of slow first connections; and the prices |
| 2026-12-24, later | Agreed with the owner: TEPCO is told once the dashboard is public, so that the message can carry its address; until then the TEPCO sources are captured from the laptop. Step 10's order changed to match: the catch-up now, the network after the message. The dashboard's foundation is thereby on the way to the fix |
