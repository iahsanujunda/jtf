# The dashboard's foundation: mockups

For [step 1](../README.md). Open [board.png](board.png) for every screen on one page, or [board.html](board.html) in a browser to see the captures at full size. **Settled on 2026-12-05:** what was decided from it is listed below.

## How they were made

Captured on 2026-12-05 on branch `phase2-plan`, from `main` at `4dd3a8e`:

- **Today** is empty: no dashboard exists. The bidder's figures live in MLflow and the notebooks; captures are watched in Dagster's UI on one machine and on healthchecks.io.
- **After** is a throwaway prototype (Vite, React, TypeScript, MUI with a theme of its own), never committed. It reads two fixture snapshots cut from real rows in prod, read-only:
  - *How we did:* the recorded backtests to October 2026 of the model (`623db0c2`) and the scaled seven-day mean (`73df2064`), over the held-back months July to October, the last 30 days of them in the daily chart and half hour by half hour.
  - *Captures:* `dwd_source_captures` and the seed of missed captures, 16 November to 5 December, with each day's status worked out against the source's schedule and grace before it reaches the page.
- Every figure on a page is a field of its fixture, as it will be a column of an `ads_dash_*` table: the prototype formats and computes nothing.
- Sizes: Pixel 7 (`-phone`) and 1440×900 (`-desktop`), full-page, at twice the pixel density.
- Colours: the owner's five (`#C5C392`, `#EC7505`, `#8C271E`, `#0D1F22`, `#264027`) and steps derived from them. The three series colours and the three status colours each passed a check of lightness, colour-blind separation and contrast against the card (`#F6F5EA`).

## Screens

| Screen | Today | After |
| --- | --- | --- |
| Bidder's page, *How we did* | None | [desktop](after-how-we-did-desktop.png), [phone](after-how-we-did-phone.png) |
| Operator's page, *Captures* | None | [desktop](after-captures-desktop.png), [phone](after-captures-phone.png) |
| A day, one block per half hour | None | [desktop](blocks-desktop.png), [phone](blocks-phone.png) |
| The daily chart, A: how much closer than the rule | None | [desktop](daily-closer-desktop.png), [phone](daily-closer-phone.png) |
| The daily chart, B: both misses side by side | None | [desktop](daily-both-desktop.png), [phone](daily-both-phone.png) |
| A card whose figure needs a look, with an invented value | None | [desktop](card-states-desktop.png) |
| A term's definition, shown on demand | None | [desktop](term-desktop.png), [phone](term-phone.png) |

## Settled from the board

- **A card's colour means its state, never decoration** (2026-12-05). The first board gave the leading card an orange top edge to mark it as ours; it said nothing. Cards are neutral, and when a figure should be checked before it is relied on the whole card changes, border and background, with the reason in words.
- **A day is drawn as blocks, one per half hour** (2026-12-05), not as a smoothed curve: a bid is made per half hour, the values are half-hour averages, and a curve invents a shape between them. Each block runs from the low value to the high one and leaves the space under it empty, with the forecast as a bar across it. The actual is a darker bar in the same block, joined to it by a stem where it fell outside the range, so a miss is read off the block itself. The chart has no lines: the simple rule's values are in the tooltip, and what each half hour saved against it is a row of small bars under the blocks, on the same time axis and in the daily chart's colours. Both were first stepped lines over the blocks, and competed with them. A first version filled each block from zero to the forecast, which hid the range's lower edge and read as heavier than the curve it replaced. The day view takes the full width, and any day of the daily chart can be picked.
- **The chart library question fell away with the curve:** blocks and steps are rectangles and lines on a scale. The first board drew the curve with visx and with Observable Plot, and the two looked the same.

- **No yen on the page until it is true** (2026-12-05). The first board showed a "cost of misses": each half hour's miss in kWh times its spot price. That is the value of the energy mis-sold, not what the miss cost: the cost is the miss times the gap between the spot price and the imbalance price, it depends on the miss's direction, and imbalance prices are not captured. Only the price-weighted percentage had been examined ([notebook 12](../../../../notebooks/12_tepco_forecast_as_yardstick.ipynb), section 5). So the page shows a miss in MW and as a share of capacity, says in words why there is no yen, and gives the price-weighted comparison as one figure beside the plain one. Yen returns once a notebook on imbalance prices shows what a miss cost.
- **No explainer copy** (2026-12-05). The page holds labels, units, legends and a state's reason, and nothing that explains how to read it: no sentence restating a chart, no subtitle saying what a bar means, no note on why a figure is absent. If a chart needs a sentence, the chart is changed. Cut from the earlier boards: the headline sentence, the banner's explanation of a backtest, the cards' notes, each chart's subtitle, the comparison printed under each pair of bars, the paragraph on yen, and the line on how a missed capture is recorded. Captions on the board itself are not part of the page.
- **A term the page can't avoid is marked and defined on demand** (2026-12-05): "best simple rule" carries a dotted underline and a small mark, and its definition shows on hover, focus or tap. The name stays; the definition is one sentence.

- **The daily chart shows how much closer the forecast was than the rule,** one bar a day (2026-12-05). Both misses side by side were drawn too: they show how hard a day was, but answer the page's question only by comparing sixty bars, and crowd a phone. A day's size is in the half-hour view under it.

## Left as they are

- **Captures:** late has not happened since 16 November, so its mark shows only in the legend.
- **Blue for the rule is outside the palette:** a second series needs a hue that stays apart from orange for colour-blind readers.
