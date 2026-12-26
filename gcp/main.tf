terraform {
  required_version = ">= 1.6.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

resource "random_password" "db_password" {
  length  = 32
  special = false
}

resource "random_password" "jwt_key" {
  length  = 48
  special = false
}

resource "random_password" "cookie_secret" {
  length  = 48
  special = false
}

resource "random_password" "encryption_key" {
  length  = 48
  special = false
}

resource "google_storage_bucket" "media" {
  name                        = "${var.project_id}-${var.service_name}-media"
  location                    = var.region
  uniform_bucket_level_access = true
}

resource "google_sql_database_instance" "postgres" {
  name             = "${var.service_name}-pg17"
  database_version = "POSTGRES_17"
  region           = var.region

  settings {
    tier = var.db_tier
    database_flags {
      name  = "jit"
      value = "off"
    }
    backup_configuration {
      enabled = true
    }
  }
  deletion_protection = false
}

resource "google_sql_database" "store" {
  name     = "xclade_store"
  instance = google_sql_database_instance.postgres.name
}

resource "google_sql_user" "store" {
  name     = "xclade"
  instance = google_sql_database_instance.postgres.name
  password = random_password.db_password.result
}

resource "google_cloud_run_v2_service" "store" {
  name     = var.service_name
  location = var.region

  template {
    scaling {
      min_instance_count = 1
      max_instance_count = 10
    }

    volumes {
      name = "cloudsql"
      cloud_sql_instance {
        instances = [google_sql_database_instance.postgres.connection_name]
      }
    }

    containers {
      image = var.container_image
      ports {
        container_port = 8080
      }
      volume_mounts {
        name       = "cloudsql"
        mount_path = "/cloudsql"
      }
      env {
        name  = "APP_ENV"
        value = "production"
      }
      env {
        name  = "STORE_NAME"
        value = var.store_name
      }
      env {
        name  = "XCLADE_API_URL"
        value = var.xclade_api_url
      }
      env {
        name  = "XCLADE_PAIRING_TOKEN"
        value = var.pairing_token
      }
      env {
        name  = "DATABASE_SSL"
        value = "false"
      }
      env {
        name  = "DATABASE_SSL_ALLOW_INSECURE"
        value = "true"
      }
      env {
        name  = "DATABASE_URL"
        value = "postgres://xclade:${random_password.db_password.result}@/xclade_store?host=/cloudsql/${google_sql_database_instance.postgres.connection_name}"
      }
      env {
        name  = "JWT_SIGNING_KEY"
        value = random_password.jwt_key.result
      }
      env {
        name  = "COOKIE_SECRET"
        value = random_password.cookie_secret.result
      }
      env {
        name  = "MASTER_ENCRYPTION_KEY"
        value = random_password.encryption_key.result
      }
      env {
        name  = "PUBLIC_BASE_URL"
        value = var.external_api_url
      }
      startup_probe {
        http_get {
          path = "/healthz"
          port = 8080
        }
      }
    }
  }
}

resource "google_cloud_run_v2_service_iam_member" "public" {
  location = google_cloud_run_v2_service.store.location
  name     = google_cloud_run_v2_service.store.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}

output "store_url" {
  value = google_cloud_run_v2_service.store.uri
}

output "embedded_admin_url" {
  value = "${google_cloud_run_v2_service.store.uri}/app"
}
