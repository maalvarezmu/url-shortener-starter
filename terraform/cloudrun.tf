# Servicios de Cloud Run: backend y frontend.
# Los secretos se inyectan como variables de entorno desde Secret Manager
# (value_source.secret_key_ref), nunca como texto plano.

# --- Cuenta de servicio del backend ---
resource "google_service_account" "backend" {
  account_id   = "sa-backend"
  display_name = "Cloud Run backend"
}

# --- Cuenta de servicio del frontend ---
resource "google_service_account" "frontend" {
  account_id   = "sa-frontend"
  display_name = "Cloud Run frontend"
}

# El backend necesita leer los dos secretos.
resource "google_secret_manager_secret_iam_member" "backend_db_password" {
  secret_id = google_secret_manager_secret.db_password.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.backend.email}"
}

resource "google_secret_manager_secret_iam_member" "backend_shared_secret" {
  secret_id = google_secret_manager_secret.shared_secret.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.backend.email}"
}

# El frontend solo necesita el secreto compartido.
resource "google_secret_manager_secret_iam_member" "frontend_shared_secret" {
  secret_id = google_secret_manager_secret.shared_secret.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.frontend.email}"
}

# El backend necesita conectarse a Cloud SQL.
resource "google_project_iam_member" "backend_sql_client" {
  project = var.project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${google_service_account.backend.email}"
}

# ---------------------------------------------------------------------------
# BACKEND
# ---------------------------------------------------------------------------
resource "google_cloud_run_v2_service" "backend" {
  name     = "backend"
  location = var.region
  deletion_protection = false
  
  template {
    service_account = google_service_account.backend.email

    # Conexion a Cloud SQL por socket Unix.
    volumes {
      name = "cloudsql"
      cloud_sql_instance {
        instances = [google_sql_database_instance.pg.connection_name]
      }
    }

    containers {
      image = local.backend_image

      volume_mounts {
        name       = "cloudsql"
        mount_path = "/cloudsql"
      }

      # DB_HOST apunta al socket de Cloud SQL (el README contempla este caso).
      env {
        name  = "DB_HOST"
        value = "/cloudsql/${google_sql_database_instance.pg.connection_name}"
      }
      env {
        name  = "DB_NAME"
        value = google_sql_database.shortener.name
      }
      env {
        name  = "DB_USER"
        value = google_sql_user.shortener.name
      }

      # Secretos inyectados como variables de entorno (NO texto plano).
      env {
        name = "DB_PASSWORD"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.db_password.secret_id
            version = "latest"
          }
        }
      }
      env {
        name = "SHARED_SECRET"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.shared_secret.secret_id
            version = "latest"
          }
        }
      }
    }
  }

  depends_on = [
    null_resource.build_backend,
    google_secret_manager_secret_iam_member.backend_db_password,
    google_secret_manager_secret_iam_member.backend_shared_secret,
    google_project_iam_member.backend_sql_client,
  ]
}

# ---------------------------------------------------------------------------
# FRONTEND
# ---------------------------------------------------------------------------
resource "google_cloud_run_v2_service" "frontend" {
  name     = "frontend"
  location = var.region
  deletion_protection = false
  
  template {
    service_account = google_service_account.frontend.email

    containers {
      image = local.frontend_image

      # El frontend habla con el backend por su URL de Cloud Run.
      env {
        name  = "BACKEND_URL"
        value = google_cloud_run_v2_service.backend.uri
      }

      env {
        name = "SHARED_SECRET"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.shared_secret.secret_id
            version = "latest"
          }
        }
      }
    }
  }

  depends_on = [
    null_resource.build_frontend,
    google_secret_manager_secret_iam_member.frontend_shared_secret,
  ]
}

# ---------------------------------------------------------------------------
# Acceso publico
# ---------------------------------------------------------------------------
# El frontend es publico: cualquiera puede abrirlo en el navegador.
resource "google_cloud_run_v2_service_iam_member" "frontend_public" {
  name     = google_cloud_run_v2_service.frontend.name
  location = var.region
  role     = "roles/run.invoker"
  member   = "allUsers"
}

# El backend tambien es invocable, pero la app solo responde con el
# X-Shared-Secret correcto (devuelve 401 sin el). El frontend lo llama
# directamente por HTTPS con ese encabezado.
resource "google_cloud_run_v2_service_iam_member" "backend_public" {
  name     = google_cloud_run_v2_service.backend.name
  location = var.region
  role     = "roles/run.invoker"
  member   = "allUsers"
}
