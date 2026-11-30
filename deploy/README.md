# deploy

Everything GCP-specific; the app knows nothing about where it runs. Nothing here is tied to one account: a fork deploys its own copy by filling in `terraform.tfvars` from the examples and running `make bootstrap` (a `make init` wizard comes in phase 4). See the PRD's "Deploying your own copy".

| Path | Holds | Phase |
| --- | --- | --- |
| [contract/](contract/) | `settings.example.env`: every variable the image reads, names only | 1 |
| `models.yaml` | Production model version per model; changed only by promotion PRs | 3 |
| [dagster/](dagster/) | Prod Dagster configuration and the VM's services | 1 |
| [bootstrap/](bootstrap/) | Run once from a laptop: APIs, state bucket, GitHub access, CI service accounts, budget | 1 |
| [terraform/](terraform/) | Modules and per-environment configuration | 1 |
| [scripts/](scripts/) | `bootstrap.sh`, which `make bootstrap` runs; later `init.py`, an optional setup wizard (phase 4) | 1 |

Tests: `terraform fmt -check` and `terraform validate` on every root, with no access to the cloud, on every PR that touches `deploy/` (CI's `deploy` job). No `terraform plan` in CI: it would need an account that can read all of prod within reach of a pull request, so the plan is read by the owner before every apply.

How to deploy each environment will be written here as it becomes real. In phase 1, prod gets the capture slice first (raw bucket, Artifact Registry, the capture job and its schedules), then Dagster (VM, Cloud NAT, Cloud SQL).
