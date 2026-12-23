# Data sources and attribution

This project reads public data from four sources and reproduces some of it in this repository. Each source sets conditions for that, and this page is where they are met: the credit each one asks for, what its terms say, and where its data appears here.

The terms were read on 2026-12-23 and are quoted in translation. They can change; the linked pages decide, not this summary.

**The project is personal and non-commercial.** Two of the four sources allow what is done here only on that footing. Anyone who forks it for another purpose has to read the terms again: see [If you reuse this](#if-you-reuse-this).

## Credits

| Source | Data | Credit |
| --- | --- | --- |
| TEPCO Power Grid, *Denki Yoho* (でんき予報) | Area demand and generation actuals, the area's forecasts and plans, the demand outlook | © 東京電力 (TEPCO Power Grid, Inc.) |
| Japan Electric Power Exchange (JEPX) | Day-ahead spot market results | Source: Japan Electric Power Exchange (JEPX), <https://www.jepx.jp/> |
| Open-Meteo | Weather forecasts from the models JMA MSM, JMA GSM and ECMWF IFS 0.25° | [Weather data by Open-Meteo.com](https://open-meteo.com/), under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| Agency for Natural Resources and Energy, the renewable energy application site | Installed solar capacity under FIT and FIP, by municipality | 出典：再生可能エネルギー電子申請サイト (<https://www.fit-portal.go.jp/>) |

**Changes made.** Files under the test folders are shortened copies of the files as downloaded. Every figure, table and chart elsewhere is this project's own work on the data: converted, joined, aggregated or forecast. None of it is the sources' own statement, and no source endorses this project.

## Where source data appears

| Place | What it holds |
| --- | --- |
| [jtf/tests/fixtures/raw/](jtf/tests/fixtures/raw/) | Shortened copies of real files from all four sources, for the parsers' tests |
| [e2e_tests/world/](e2e_tests/world/) | Raw files of a few days from TEPCO, Open-Meteo and the capacity site, for the end-to-end tests |
| [notebooks/](notebooks/) | Values, tables and charts in the notebooks' saved outputs |
| [docs/](docs/) | Figures quoted in the plans and progress notes, and captures of the dashboard's mockups drawn on real rows |
| The dashboard, once built | Figures derived from all four, with these credits in its footer |

The raw files themselves, the warehouse and the trained models are not in this repository.

## What each source's terms say

### TEPCO

From the group's [site terms](https://www.tepco.co.jp/legal/), under copyright:

> Copyright and other rights in the information, company logos, trademarks, images, video, audio and so on provided on this site belong to our group unless otherwise noted. Without the prior written consent of our group, using them beyond personal private use, or diverting or reproducing them, as they are or modified, is prohibited, whatever the medium or means.

From the [page where permission to reprint is requested](https://www.tepco.co.jp/info/rep-j.html):

> For non-commercial and personal use, no application is needed, on condition that the copyright notice 「東京電力」 is attached. In other cases, apply to us for permission with the form below.

- **What this project relies on:** the second passage. The use is personal and non-commercial, and the notice is the credit above
- **Automated download:** neither page mentions it, nor does the forecast pages' own [handling and disclaimer page](https://www.tepco.co.jp/forecast/html/others-j.html). Neither host serves a `robots.txt`. The captures take about a dozen small files a day
- **No warranty, and no notice of change:** the disclaimer says published values "may be corrected going back into the past", that the CSV layout may change without notice, and that the service may stop without notice
- **Links:** the site terms ask anyone who sets a link to the site to send their name, contact details and the addresses involved beforehand

### JEPX

From its [disclaimer and copyright page](https://www.jepx.jp/disclaimer/):

> Copyright in the content of this website belongs to the exchange. When using it, state the source.

- **What this project relies on:** that sentence; the source is stated above
- **Automated download:** not mentioned, and there is no `robots.txt`. One file is taken a day
- **Links:** allowed in principle, but the page lists "links to pages other than the top page" among those it declines

### Open-Meteo

From its [licence page](https://open-meteo.com/en/licence):

> API data are offered under Attribution 4.0 International (CC BY 4.0). […] You must give appropriate credit, provide a link to the licence, and indicate if changes were made. […] You must include a link next to any location Open-Meteo data are displayed.

From its [terms](https://open-meteo.com/en/terms):

> You may only use the free API services for non-commercial purposes.

- **What this project relies on:** the licence for what is reproduced, and the free API for the daily capture, which is why the project has to stay non-commercial or move to a paid plan
- **The models behind it:** the forecasts are those of the Japan Meteorological Agency (MSM, GSM) and of ECMWF (IFS), redistributed by Open-Meteo; its licence page links each provider's own terms

### The renewable energy application site

From its [notes on use](https://www.fit-portal.go.jp/Terms), which follow the Government of Japan Standard Terms of Use, version 2.0, and say they are compatible with CC BY 4.0:

> The information published on this site may be freely used by anyone, by copying, public transmission, translation, adaptation and so on, in accordance with 1) to 6) below. Commercial use is also possible. […] When using the content, state the source. […] When using the content edited or processed, state, apart from the source above, that it was edited or processed. Publishing or using edited or processed information as though the State had made it is prohibited.

- **What this project relies on:** all of it; the source is stated above, and the capacity estimate built from these files is this project's own
- **Older releases** are read from copies of the site's page kept by the Internet Archive's Wayback Machine. The source of the figures is still the site

## If you reuse this

- **For personal, non-commercial work:** keep this file and its credits with whatever you publish
- **For anything else:** TEPCO's data needs its written permission, through the form on its page; Open-Meteo's free API may not be used, and a paid plan is needed. JEPX's and the capacity site's conditions stay as above
- **Wherever a figure derived from these sources is shown,** show the credits beside it or one link away
