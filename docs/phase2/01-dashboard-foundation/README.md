# The dashboard's foundation

> **Status:** Approved, 2026-12-05. Pull requests: none yet.

## Goal

A public page that shows what the project already produces, built so that every later step of [phase 2](../README.md) can add its section to it. After this step there is an address anyone can open, with two sections on real data, and the path from a warehouse table to a public page exists end to end: a table shaped for the page, a daily snapshot, the app, the service.

Who reads the dashboard and what each page is for: [dashboard.md](../../dashboard.md). How it is kept safe and why it never computes: [the phase plan](../README.md#the-dashboard).

## Success criteria

- The public address shows the operator's *Captures* section and the bidder's *How we did* section from real snapshots. Checked by opening it, signed out, on a phone and on a desktop.
- A past day opens as it looked then. Checked by a browser test on two fixture snapshots of different days, and by hand on two real ones.
- Each page says when its data was exported. Checked by a browser test.
- The service's account can read the snapshot bucket and nothing else. Checked by asking as that account for a BigQuery table, the raw bucket and a secret, and being refused each time.
- A snapshot holds only the fields the app expects. Checked by a test that fails when a column is added to an `ads_dash_*` table without being listed.
- No figure is computed in the app. Checked in review, and by the snapshot's fields carrying every number a page shows.
- The service can't grow past its cap. Checked in the service's settings after `terraform apply`.
- The screens match the mockups, or the difference is a recorded departure. Checked by captures of the build beside the board.

## Out of scope

- **The checks section of the operator's page.** Check results live only in Dagster's own state today; the table that records them comes with monitoring (step 5).
- **Tomorrow's forecast.** No daily run exists yet (step 3).
- **Updates without the laptop.** The export runs in Dagster, which is local until step 2. The page says when its data was exported.
- **Sharing the address.** It waits for the data terms and the attribution (step 0).
- **A domain of its own, Japanese text, a dark theme.** Later, if wanted.

## Decisions

- **D1.** Public, both pages, no login; the service reads only its snapshot bucket. Agreed 2026-12-04. Preferred over a login on the operator's page: nothing on it is secret in a public repository, and one open service with one right is simpler to reason about than two kinds of visitor.
- **D2.** The app formats and never computes: every figure is a column of an `ads_dash_*` table. Agreed 2026-12-04.
- **D3.** A screen is settled from a mockup board before it is built. Agreed 2026-12-04.
- **D4.** *How we did* is drawn first from the backtests that exist and says so on the page; it switches to published forecasts in step 6. It shows a miss in MW and as a share of capacity, with the price-weighted comparison as one figure beside the plain one, and no yen: what a miss costs depends on its direction and on the imbalance price, which is not captured, and miss × spot price is the value of the energy mis-sold, not a cost (agreed 2026-12-05). Yen returns once a notebook on imbalance prices has shown what a miss cost.
- **D5.** The checks section waits for step 5 (see Out of scope). Preferred over recording dbt's test results early: that table's shape belongs to monitoring's design, and a half version would be rebuilt.
- **D6.** The app is built with MUI under a theme of its own, with React, Vite, TypeScript, Vitest and Playwright. Agreed 2026-12-05. Preferred over Tailwind with unstyled parts: the owner knows it, and a page with two tabs, a few cards and a table gains little from building each by hand. Charts are drawn with a lower-level library, not a chart kit: the forecast's range, the strip of days and the heatmap to come are the product, and kits make exactly those hard.
- **D7.** The palette is the owner's five colours (`#C5C392`, `#EC7505`, `#8C271E`, `#0D1F22`, `#264027`), with the steps derived from them on the [board](mockups/board.png). Agreed 2026-12-05.
- **D8.** A day is drawn as blocks, one per half hour, each from the low value to the high one with the forecast as a bar across it and the actual as a darker bar in the same block, joined by a stem where it fell outside the range; no lines, the comparison with the simple rule as a row of small bars under the blocks, what each half hour saved against it; no smoothed curve, and no block filled from zero. Agreed 2026-12-05. A bid is made per half hour and the values are half-hour averages. Charts are drawn in SVG on d3's scales, with no chart library: blocks and steps need nothing more. Answers Q6.
- **D9.** A card's colour means its state, never decoration: neutral by default, the whole card (border and background) changed, with the reason in words, when its figure should be checked before it is relied on. Agreed 2026-12-05.
- **D10.** No explainer copy: the page holds labels, units, legends and a state's reason; a chart that needs a sentence to be read is changed, not captioned. A term the page can't avoid ("best simple rule") is marked and defined in a tooltip, on hover, focus or tap. Agreed 2026-12-05. The reasons a figure is shown as it is live in these docs, not on the page.
- **D11.** The daily chart shows how much closer the forecast was than the rule, one bar a day; a day's own size is in the half-hour view. Agreed 2026-12-05, over both misses side by side. Answers Q4 and Q5 with the board: the held-back months of the recorded backtest, their last 30 days day by day; captures as a square a day per source.
- **D12.** The dashboard has an image of its own: the built app and a small server, nothing of the pipeline. Agreed 2026-12-05. The PRD put it in the pipeline's image; a public service should not carry code it never runs, and 1.2 GB starts slowly. The PRD is corrected with the build.
- **D13.** The server fetches snapshots from the private bucket under two fixed paths, the list of days and one day's section; the browser never names the bucket. Agreed 2026-12-05.
- **D14.** A snapshot is `snapshots/YYYY-MM-DD/<section>.json` with a `manifest.json` per day naming its sections and their versions, and `days.json` listing the days. A new section is a new file; an older day lacks it. Agreed 2026-12-05.
- **D15.** The export is a Dagster asset downstream of the `ads_dash_*` tables, so a snapshot follows every rebuild; a day's files are overwritten until the day ends, then left alone. Agreed 2026-12-05.
- **D16.** A release is looked at on a tagged revision with no traffic. Its address is public but unlinked, and shows nothing the public page won't. Agreed 2026-12-05.
- **D17.** The app is released by a second job in `release.yml`, run when `dashboard/` changes, behind the same approval. Agreed 2026-12-05.

## Open questions

| # | Question | Default |
| --- | --- | --- |
| Q1 | ~~One image or two~~ | Answered by D12 |
| Q2 | ~~How the service reads snapshots~~ | Answered by D13 |
| Q3 | ~~A snapshot's layout~~ | Answered by D14 |
| Q4 | ~~Which backtest *How we did* shows~~ | Answered by D11 |
| Q5 | ~~What *Captures* shows~~ | Answered by D11 |
| Q6 | ~~The chart library~~ | Answered by D8 |
| Q7 | ~~When the export runs~~ | Answered by D15 |
| Q8 | ~~The preview address~~ | Answered by D16 |
| Q9 | ~~How the app is released~~ | Answered by D17 |

## Build order

1. **Mockups.** A prototype of the two sections on fixture snapshots cut from real rows; captures at phone and desktop sizes on one board. Q4, Q5 and the chart library are settled from it. Then Approved
2. **`changes.md`:** before, after and tests, written once the screens are settled
3. **The tables:** `ads_dash_*` models for the two sections, with their tests, tried on real data
4. **The export,** with the test that holds a snapshot to its fields
5. **The app** on fixtures: the shell, the two sections, the day picker; component and browser tests
6. **The service:** Terraform for the bucket, the account, the service and its cap; the release job; a preview
7. **Real data:** the first real snapshots, the refusals checked, captures of the build beside the mockups

## Progress

- **2026-12-05, night.** `changes.md` written: a seed for the capture schedule, five `ads_dash_*` tables, the export with its list of fields, the app's layout and its small server, the Terraform module and two release jobs, the tests by file, and five pull requests in order. Two things it had to settle: a capture not yet seen is `pending` in the table and becomes due or missed in the export, which is given its time, since no model reads the clock; and the store gains an overwriting `put` for snapshots only.
- **2026-12-05, night.** Approved: the six questions about serving and release take their defaults (D12 to D17). Next: `changes.md`.
- **2026-12-05, evening.** The screens are settled: no explainer copy, the rule defined in a tooltip, the daily chart as one bar a day. Left before Approved: the open questions about how it is served and released (Q1 to Q3, Q7 to Q9), each with its default.
- **2026-12-05, later.** Settled from the board with the owner: a card's colour means its state; a day is drawn as half-hour blocks from low to high with the forecast and the actual as bars, no lines; no yen until imbalance prices are examined. The board redrawn to match, on the units the data supports.
- **2026-12-05.** Research into public examples (Solar Forecast Arbiter's reports, Open Climate Fix's forecast dashboard, grid operators' forecast pages, status pages) and into showing a forecast's range; MUI and the palette agreed. The mockup board made: both sections at phone and desktop sizes on fixtures cut from real rows, and one chart drawn in two libraries. Found on the way: no capture has been late since 16 November, and one was missed.
- **2026-12-04.** Written as Proposed, with the public-access design and the working loop agreed the same day.

## Index

- [mockups/](mockups/README.md): the board, its captures, how they were made and what it asks
- [changes.md](changes.md): before, after, tests and departures
