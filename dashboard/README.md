# dashboard

Phase 2, with the daily forecast it watches. A React app built into the same image and served by a Cloud Run service that scales to zero. It never queries BigQuery: it reads the daily JSON snapshots the evaluate step exports to Cloud Storage, one folder per day, so it can show any past day as it looked then.

Who reads it and what each page shows: [docs/dashboard.md](../docs/dashboard.md). Two pages: one for the people who submit the bid (tomorrow's forecast with its range, and how recent forecasts did against the baselines, in money), one for those who operate the system (captures, checks, model health, accuracy and drift over time, a candidate in shadow).

Local development: `npm run dev` against a snapshot copied from dev, or against fixtures.

Tests: Vitest, next to the components, against fixture snapshots. The dashboard owns its tests; it never depends on a live pipeline to test.
