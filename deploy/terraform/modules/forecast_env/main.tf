# One environment's capture slice: the raw bucket, one Cloud Run job per capture source,
# and the schedules that start them. Capture deliberately depends on nothing else.

locals {
  labels = { app = "jtf", env = var.env }
  # Keys use underscores; Cloud Run and Cloud Scheduler names need hyphens.
  job_names = { for key, _ in var.capture_sources : key => "jtf-fetch-${replace(key, "_", "-")}" }
  job_args = {
    for key, job in var.capture_sources :
    key => concat(["fetch", "--source", coalesce(job.source, key)], job.extra_args)
  }
}

# The raw bucket holds files that can't be fetched again: forecasts as they were published,
# and each day's version of files TEPCO later rewrites. Hence three guards: Terraform refuses
# any plan that destroys it, a deleted or overwritten file can be restored for 90 days (the
# maximum), and a lien stops the project from being deleted.
resource "google_storage_bucket" "raw" {
  project                     = var.project_id
  name                        = "${var.project_id}-raw"
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  labels                      = local.labels

  soft_delete_policy {
    retention_duration_seconds = 7776000
  }

  lifecycle {
    prevent_destroy = true
  }
}

data "google_project" "this" {
  project_id = var.project_id
}

resource "google_resource_manager_lien" "keep_project" {
  parent       = "projects/${data.google_project.this.number}"
  restrictions = ["resourcemanager.projects.delete"]
  origin       = "jtf-terraform"
  reason       = "Holds the raw bucket, whose files can't be fetched again"
}

resource "google_service_account" "fetch" {
  project      = var.project_id
  account_id   = "jtf-fetch"
  display_name = "Capture job: writes raw files"
}

# objectCreator can create objects but not delete or overwrite them:
# raw files stay create-only even if the code has a bug.
resource "google_storage_bucket_iam_member" "fetch_creates_raw" {
  bucket = google_storage_bucket.raw.name
  role   = "roles/storage.objectCreator"
  member = "serviceAccount:${google_service_account.fetch.email}"
}

# Reading and listing let history loads resume and re-captures find the last Last-Modified.
# Neither role can delete or overwrite, so raw files stay create-only.
resource "google_storage_bucket_iam_member" "fetch_reads_raw" {
  bucket = google_storage_bucket.raw.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.fetch.email}"
}

# The healthchecks.io project ping key; each job pings its own slug with it.
# Container only: the value is added with `gcloud secrets versions add`, so it never
# appears in git or in Terraform state.
resource "google_secret_manager_secret" "healthcheck_ping_key" {
  project   = var.project_id
  secret_id = "jtf-healthcheck-ping-key"
  labels    = local.labels

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_iam_member" "fetch_reads_ping_key" {
  project   = var.project_id
  secret_id = google_secret_manager_secret.healthcheck_ping_key.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.fetch.email}"
}

resource "google_cloud_run_v2_job" "capture" {
  for_each = var.capture_sources

  project             = var.project_id
  name                = local.job_names[each.key]
  location            = var.region
  deletion_protection = false
  labels              = local.labels

  template {
    task_count = 1

    template {
      service_account = google_service_account.fetch.email
      timeout         = "600s"
      max_retries     = each.value.task_retries

      containers {
        image = var.image
        args  = local.job_args[each.key]

        resources {
          limits = {
            cpu    = "1"
            memory = "512Mi"
          }
        }

        env {
          name  = "JTF_RAW_URL"
          value = "gs://${google_storage_bucket.raw.name}"
        }
        env {
          name  = "JTF_IMAGE_DIGEST"
          value = var.image
        }
        env {
          name = "JTF_HEALTHCHECK_PING_KEY"
          value_source {
            secret_key_ref {
              secret  = google_secret_manager_secret.healthcheck_ping_key.secret_id
              version = "latest"
            }
          }
        }
      }
    }
  }

  # gcloud, which the release updates a job with, leaves its name and version on the job
  lifecycle {
    ignore_changes = [client, client_version]
  }

  depends_on = [google_secret_manager_secret_iam_member.fetch_reads_ping_key]
}

# The release may put a new image on the capture jobs and run one, and nothing else: it updates
# and runs jobs, and may hand a job the capture account, which Cloud Run asks of whoever changes
# a job that runs as it. It holds no role on the raw bucket, the warehouse or the state.
resource "google_project_iam_member" "release_updates_jobs" {
  count = var.release_service_account == null ? 0 : 1

  project = var.project_id
  role    = "roles/run.developer"
  member  = "serviceAccount:${var.release_service_account}"
}

resource "google_service_account_iam_member" "release_hands_jobs_the_capture_account" {
  count = var.release_service_account == null ? 0 : 1

  service_account_id = google_service_account.fetch.name
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${var.release_service_account}"
}

resource "google_service_account" "scheduler" {
  project      = var.project_id
  account_id   = "jtf-scheduler"
  display_name = "Cloud Scheduler: starts the capture jobs"
}

resource "google_cloud_run_v2_job_iam_member" "scheduler_runs_capture" {
  for_each = var.capture_sources

  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_job.capture[each.key].name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.scheduler.email}"
}

resource "google_cloud_scheduler_job" "capture" {
  for_each = var.capture_sources

  project          = var.project_id
  region           = var.region
  name             = local.job_names[each.key]
  schedule         = each.value.schedule
  time_zone        = "Asia/Tokyo"
  attempt_deadline = "60s"

  retry_config {
    retry_count = 1
  }

  http_target {
    http_method = "POST"
    uri         = "https://run.googleapis.com/v2/${google_cloud_run_v2_job.capture[each.key].id}:run"

    oauth_token {
      service_account_email = google_service_account.scheduler.email
      scope                 = "https://www.googleapis.com/auth/cloud-platform"
    }
  }

  depends_on = [google_cloud_run_v2_job_iam_member.scheduler_runs_capture]
}
