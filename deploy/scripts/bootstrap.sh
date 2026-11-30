#!/usr/bin/env bash
# `make bootstrap`: applies deploy/bootstrap with your own gcloud login, then tells GitHub what CI
# needs to reach the projects. Safe to run again: it plans first, applies only on a typed yes, and
# does nothing where nothing has changed.
#
# The first run on an account has nowhere to keep its state, since it is what creates the state
# bucket. It starts with the state in a local file and moves it into the bucket at the end.
set -euo pipefail

cd "$(dirname "$0")/../bootstrap"

if [ ! -f terraform.tfvars ]; then
  echo "Copy deploy/bootstrap/terraform.tfvars.example to terraform.tfvars and fill it in." >&2
  exit 1
fi
value() { sed -n "s/^$1 *= *\"\(.*\)\" *\$/\1/p" terraform.tfvars; }
prod=$(value prod_project_id)
repo=$(value github_repository)
if [ -z "$prod" ] || [ -z "$repo" ]; then
  echo "terraform.tfvars must set prod_project_id and github_repository." >&2
  exit 1
fi
bucket="$prod-tfstate"

if gcloud storage buckets describe "gs://$bucket" --project="$prod" >/dev/null 2>&1; then
  first_run=false
  rm -f backend_override.tf
  if [ -s terraform.tfstate ] && ! gcloud storage objects describe "gs://$bucket/bootstrap/default.tfstate" >/dev/null 2>&1; then
    # A first run that applied and stopped before its last step: the state is still the local file
    terraform init -input=false -migrate-state -force-copy -backend-config="bucket=$bucket"
  else
    terraform init -input=false -backend-config="bucket=$bucket"
  fi
else
  first_run=true
  echo "No bucket gs://$bucket (or no access to it): taking this as the account's first run."
  echo "Its plan creates everything. If the projects are already set up, answer no and check your gcloud login."
  # An override file replaces the backend declared in backend.tf for as long as it exists
  printf 'terraform {\n  backend "local" {}\n}\n' > backend_override.tf
  terraform init -input=false -reconfigure
fi

# Exit code 0: nothing to change. 2: changes to apply. Anything else: the plan failed.
changes=0
terraform plan -input=false -out=bootstrap.tfplan -detailed-exitcode || changes=$?
if [ "$changes" -eq 2 ]; then
  read -r -p "Apply this plan? Only 'yes' applies it: " answer || answer=no
  if [ "$answer" != yes ]; then
    rm -f bootstrap.tfplan
    echo "Nothing applied."
    exit 1
  fi
  terraform apply -input=false bootstrap.tfplan
elif [ "$changes" -ne 0 ]; then
  rm -f bootstrap.tfplan
  exit "$changes"
fi
rm -f bootstrap.tfplan

if [ "$first_run" = true ]; then
  rm backend_override.tf
  terraform init -input=false -migrate-state -force-copy -backend-config="bucket=$bucket"
  echo "State moved to gs://$bucket/bootstrap. The local terraform.tfstate files can be deleted."
fi

# What the workflows read (.github/workflows/README.md)
declare -A variables=(
  [GCP_DEV_PROJECT]=$(value dev_project_id)
  [GCP_PROD_PROJECT]=$prod
  [GCP_REGION]=$(echo var.region | terraform console | tr -d '"')
  [GCP_WORKLOAD_IDENTITY_PROVIDER]=$(terraform output -raw workload_identity_provider)
  [GCP_CI_DEV_SERVICE_ACCOUNT]=$(terraform output -raw ci_dev_service_account)
  [GCP_CI_RELEASE_SERVICE_ACCOUNT]=$(terraform output -raw ci_release_service_account)
)
if gh auth status >/dev/null 2>&1; then
  for name in $(printf '%s\n' "${!variables[@]}" | sort); do
    gh variable set "$name" --repo "$repo" --body "${variables[$name]}"
  done
  # A release may act on prod only from the GitHub environment `prod`. GitHub makes an environment
  # that a workflow names and that doesn't exist, with no approval asked: so it is made here first,
  # with whoever runs this as its reviewer and `main` as its only branch.
  if gh api "repos/$repo/environments/prod" >/dev/null 2>&1; then
    echo "GitHub environment prod exists: left as it is."
  else
    gh api -X PUT "repos/$repo/environments/prod" --silent --input - <<JSON
{"reviewers": [{"type": "User", "id": $(gh api user --jq .id)}],
 "deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}
JSON
    gh api -X POST "repos/$repo/environments/prod/deployment-branch-policies" --silent -f name=main
    echo "GitHub environment prod created: you approve each release, from main only."
  fi
else
  echo "The gh CLI is not logged in. Set these repository variables on $repo by hand:"
  for name in $(printf '%s\n' "${!variables[@]}" | sort); do
    echo "  $name=${variables[$name]}"
  done
  echo "And create the environment prod with a required reviewer, before the first release."
fi
