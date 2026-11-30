# bootstrap

The one step that must run before CI can deploy anything. Run once per account from a laptop with your own gcloud login (`make bootstrap`); it starts with local state, since the state bucket doesn't exist yet, and moves its state into that bucket at the end of the first run, so nothing depends on one laptop.

| Creates | Why it can't come from CI |
| --- | --- |
| Required APIs on both projects | Nothing else works without them |
| Terraform state bucket | Every other Terraform root stores its state there |
| Workload Identity Federation pool and provider, restricted to your GitHub repo | CI needs it to reach GCP at all |
| CI service accounts: one for PRs (dev), one for releases (prod), and the release account's right to push images | CI runs as these |
| The image registry, keeping the ten newest images and deleting others after 30 days | An image must be pushable before any job can name one |
| Monthly budget on your billing account | Cost alerts before anything billable exists |

Inputs come from `terraform.tfvars` (gitignored), copied from `terraform.tfvars.example`; a `make init` wizard to write it comes in phase 4. When it finishes, it sets the GitHub repository variables CI needs if the `gh` CLI is logged in, or prints them. It also creates the GitHub environment `prod` if it is missing, with whoever runs it as the required reviewer and `main` as its only branch: a release may act on prod only from that environment, and GitHub would otherwise make it on first use with no approval asked.

It is safe to run again, and is how a change to this folder is applied: it shows the plan, applies only on a typed `yes`, and does nothing where nothing has changed.

**What has and hasn't been run.** Both projects here were set up from this folder before the command existed, by the same Terraform run by hand. The command has since been run against them (no changes, variables set), and its first-run branch against made-up projects as far as the question (a plan that creates everything, on local state). The last step of a first run, moving the state into the new bucket, has not been run for real: the fork guide's proof in phase 4, standing a project up from nothing, is its test.
