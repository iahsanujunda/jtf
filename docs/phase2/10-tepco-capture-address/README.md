# An address TEPCO accepts for the capture jobs

> **Status:** Proposed, 2026-12-24. Pull requests: none yet.

## Goal

The nine TEPCO capture jobs store their files again on their own, every run, and the days lost while they could not are recorded where the warehouse reads them.

Since 20 December 2026, `tepco.co.jp` answers these jobs with `403 Forbidden`. The files they could not take are replaced daily and are gone; since 23 December they are taken by hand from a laptop. What was lost and how it was found: [the progress doc](../progress.md#capture-tepco-refuses-the-jobs).

This step was not in the plan. Its parts are placed by what they wait for: the lost captures are recorded and the warehouse caught up at once; the address waits until TEPCO has been told, which waits for the dashboard to have a public address to show ([D8](#decisions)). Until then the captures depend on one machine being awake three times a day.

## What is known

| Request | From | Answer |
| --- | --- | --- |
| The capture jobs, every run since 20 December 22:00 JST | Cloud Run in Tokyo, from its shared outbound addresses | 403 |
| The capture jobs on 20 December | The same; a second attempt in the same execution sometimes passed | 403, then 200 |
| The same code and user agent, 23 and 24 December | A laptop on a home connection | 200 |
| The capture jobs from 25 December 22:00 | Cloud Run, as before | Mixed: 403 on some fetches and 200 on others, often on the second attempt. All five morning jobs of 26 December stored their files; that evening's 19:00 forecast was refused |
| `curl` with the jobs' user agent, 24 December | A throwaway VM in Tokyo with an address of its own, in the dev project | 200 on `www` and on `www4`, each file whole |

- **The refusal follows the address, not the sender.** The user agent, which names the project and links to this repository, passes from anywhere but Cloud Run's shared addresses
- **An address of Google's in Tokyo passes,** so the refusal covers the shared addresses, not Google as a whole
- **No term forbids the download.** TEPCO's terms say nothing of automated access and neither host serves a `robots.txt` ([ATTRIBUTION.md](../../../ATTRIBUTION.md)). Why the shared addresses are refused is not known: a filter on addresses that many unrelated senders share is the likely reading, and nothing shows it was aimed at this project

**Not yet known:** whether a Cloud Run job that leaves through a gateway with a reserved address is answered like the VM. Both addresses come from the same regional ranges, so it is expected; it is proven only by one job run that way ([Q1](#open-questions)).

## Success criteria

- Each of the nine TEPCO jobs stores its files on its own schedule, with no hand capture, for seven days in a row. Checked by a query over `dwd_source_captures` that counts each source's fetches per day against its schedule and returns the days that fall short: none
- Their requests leave from the one reserved address. Checked in the gateway's own log, switched on for this, which names the address each connection left from
- The capture jobs of the other sources are unchanged. Checked by `terraform plan` showing no change to them
- healthchecks.io is green for all nine without anyone's doing. Checked on its page
- Every source and day from 20 to 22 December with no capture at all is a row of `dim_missed_captures` with its reason, every decision time left without its actuals is marked in `dws_fidelity`, and the warehouse is rebuilt past them. Checked by the seed's test, and by the newest day in `dwd_source_captures`
- The hand captures of 23 December on are told apart from the jobs'. Checked by their sidecars, which carry no image digest
- What it costs is known. Checked on the first month's bill against [Cost](#cost)

## Out of scope

- **Being told sooner.** healthchecks.io reported the failures from the first morning, by email, and they were read three days later. Where alerts go is an open decision of the [phase plan](../README.md#decisions) and belongs to monitoring
- **Capturing from outside Google Cloud.** It is the fallback if the reserved address is refused ([D4](#decisions)), not part of this step
- **Another publisher of the same figures.** Worth a notebook if TEPCO's pages become unreachable for good; TEPCO's own forecast and plan files may exist nowhere else
- **The files already lost.** No archive of them is known

## Decisions

Proposed, except where a date says agreed.

- **D1.** The TEPCO jobs leave through a network of their own with a gateway and one reserved address in Tokyo: Cloud Run's Direct VPC egress with all traffic sent through the network, Cloud NAT in manual mode, one static regional address. This is the arrangement Google documents for [a static outbound address](https://docs.cloud.google.com/run/docs/configuring/static-outbound-ip). Preferred over a Serverless VPC Access connector, which keeps instances running all day for jobs that run a few minutes; over a home machine, which takes capture off the cloud and ties it to a device and a key; and over a server at another provider, which is one more place to run and may be filtered the same way
- **D2.** Only the nine TEPCO jobs use it: the seven daily ones and the two monthly re-captures. The other sources are answered today and stay as they are; a source moves behind the address only when it refuses the shared ones too
- **D3.** The request stays what it was: the same user agent with the link to this repository, the same dozen small files a day, no retry beyond what the jobs do now. One address, never rotated, so that TEPCO can refuse this project by itself. The fix must not make the project harder to recognise or to block
- **D4.** If the reserved address is refused, or TEPCO says the download is unwelcome, the jobs stop and the address is not changed. What follows is then a new decision, between a home machine, asking TEPCO, and doing without the source
- **D5.** It is proven in prod on one job first, the next-day forecast at 19:00, with the hand capture still behind it; then the other eight. The dev project has no capture jobs and no Cloud Run, only the warehouse, so there is nothing to try it on there
- **D6.** The TEPCO sources are captured from the laptop until all nine jobs have run green for a day. Agreed 2026-12-24: run locally for as long as it takes
- **D7.** The missed captures go into `dim_missed_captures` and the warehouse is caught up first, before the address and apart from it: until then prod stops at 18 December, and the dashboard's first sections need current data
- **D8.** TEPCO is told by the owner, through its form, once the dashboard is public, so that the message carries an address where what is done with the data can be seen. Agreed 2026-12-24. The network is built after the message is sent and does not wait for a reply. Answers Q3

## Open questions

| # | Question | Default |
| --- | --- | --- |
| Q1 | Does TEPCO answer a Cloud Run job behind the reserved address as it answered the VM? | Settled by the first job in prod. Refused: D4 |
| Q2 | Google warns of connection delays "of a minute or more" when an instance starts with Direct VPC egress, and "30s or more" with Cloud NAT. A TEPCO fetch allows 30 seconds to connect and makes three attempts, and the task has one retry. Enough? | Seen on the first job. If a run fails on its first connection, the TEPCO jobs get one more task retry, not a longer timeout |
| Q3 | ~~Is TEPCO told?~~ | Answered by D8 |
| Q7 | Which of TEPCO's forms carries the message? Its terms name two: one to announce a link to its site, which asks for the linking site's address, and one to apply for reuse beyond personal use. The dashboard will link to TEPCO beside its credit, so the first applies in any case | The link form, with the download described in it: who, what, how often, and the question whether that is welcome. Read again when the dashboard is up |
| Q8 | Does the network wait for the message, or is it built beside the dashboard? Waiting keeps the order courteous and costs weeks of laptop captures, in which an evening file is lost whenever the laptop is off at its time: the next-day files are emptied before midnight (the two taken on the morning of 23 December held a header and no rows), so neither the 19:00 nor the 22:00 version can be taken the next morning. A morning file taken late is whole, but known only from its fetch: taken after 09:00, it misses that day's decision time | It waits (D8). Reversed on the owner's word |
| Q4 | The Compute Engine API is off in prod and is not managed by Terraform, like every other service of the project. Enabling it creates a default network with rules that admit SSH and RDP from anywhere, and a default service account holding the editor role | Enabled by the owner; the default network and the role removed the same day, and the service listed in `deploy/README.md` with the others. Dev, where the test enabled it on 24 December, is treated the same |
| Q5 | The network's size | One subnet of 64 addresses (`/26`), the smallest Direct VPC egress accepts; nine jobs of one task each use at most nine at once |
| Q6 | Is this incident also written up as a fault scenario? | No: the PRD's scenarios are injected and replayed, and this one happened. Its record is the progress log and this folder |

## Cost

| Item | Price | A month |
| --- | --- | --- |
| The reserved address, in use by the gateway | $0.005 an hour | About $3.65 |
| The gateway | $0.0014 an hour per instance using it | Under a cent: nine short runs a day |
| Data through the gateway | $0.045 per GiB | Under a cent: a few megabytes a day |

About **$4 a month**, nearly all of it the address. Prices from Google's pages for [Cloud NAT](https://cloud.google.com/nat/pricing) and [external addresses](https://cloud.google.com/vpc/network-pricing), read on 2026-12-24. The address must never sit reserved and unused: that costs twice as much.

## Build order

1. **This folder,** as Proposed. Approved once Q4 is settled
2. **The catch-up,** which waits for nothing: the missed captures in `dim_missed_captures`, the decision times they left without their actuals marked in `dws_fidelity`, `make dagster-update`, Dagster started, the rebuild checked in the data
3. **[The dashboard's foundation](../01-dashboard-foundation/README.md)**, a step of its own, until its address is public
4. **The message to TEPCO,** sent by the owner with the dashboard's address
5. **`changes.md`:** before, after and tests
6. **The network and one job:** the Terraform for the network, the gateway and the address, used by the 19:00 next-day forecast alone; the owner applies it. Q1 and Q2 are answered by that evening's two runs
7. **The other eight jobs,** once the first is green
8. **Built:** seven days counted, the hand capture ended, `deploy/README.md` and the capture's README true again, the bill read after a month

## Progress

- **2026-12-26.** The catch-up's code. The raw files of 19 to 26 December parsed into prod's ODS, which showed two things the plan had wrong. The two next-day files taken on the morning of 23 December were empty, a header and no rows: TEPCO empties them before midnight, so its next-day forecast and plan for target day 23 December are lost, and Q8's text is corrected. And a rebuild in dev failed the two tests that every decision time sees all of D−2 and of the week behind the seven-day mean, at four decision times: 20, 21 and 22 December, whose morning capture of the actuals was refused, and 25 December, whose hand capture came at 09:05, after the decision time. The values are in the month's file since, but a value is known from its fetch, so those four mornings did not have them. They stay empty and are marked: `dws_fidelity` has a third state, `missing`, for an input read short of its size, the two tests excuse only a decision time marked so, a new test allows the marking only where no capture of the actuals reached the decision time, and a run counts such a decision time as degraded. The sixteen source-days with no capture at all, 20 to 22 December, are rows of `dim_missed_captures`. Left for a notebook: whether such a morning should read an older day in D−2's place. From 25 December, 22:00, the jobs are answered again in part, often on the second attempt (the table above); the hand capture goes on for what is refused.
- **2026-12-24, later.** Agreed with the owner: TEPCO is told once the dashboard is public, with its address in the message, and the sources are captured from the laptop until then (D6, D8). The build order changed to match: the catch-up first, the dashboard's foundation next, then the message, then the network.
- **2026-12-24.** Written as Proposed. The same morning a throwaway VM in the dev project, in Tokyo with an address of its own, was answered 200 by both TEPCO hosts with the jobs' user agent, minutes after the 08:45 jobs were refused; it ran two minutes without a service account and was deleted. For it the Compute Engine API was enabled in dev, which created a default service account with the editor role (the role removed the same hour) and a default network with Google's four stock firewall rules (left, with no VM behind them: Q4).
- **2026-12-23.** The refusal found on picking the work up; the terms of all four sources read; the hand capture begun.

## Index

- `changes.md`: before, after, tests and departures; written once this is Approved
