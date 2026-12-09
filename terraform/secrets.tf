# Secretos en Secret Manager: DB_PASSWORD y SHARED_SECRET.
# Los valores se generan aleatoriamente aqui; nunca se escriben en el codigo ni en el repo.

# Contrasena de la base de datos, generada al azar.
resource "random_password" "db_password" {
  length  = 24
  special = false # evitamos caracteres problematicos en cadenas de conexion
}

# Secreto compartido entre frontend y backend, generado al azar.
resource "random_password" "shared_secret" {
  length  = 32
  special = false
}

# --- Secret Manager: DB_PASSWORD ---
resource "google_secret_manager_secret" "db_password" {
  secret_id = "db-password"

  replication {
    auto {}
  }

  depends_on = [google_project_service.enabled]
}

resource "google_secret_manager_secret_version" "db_password" {
  secret      = google_secret_manager_secret.db_password.id
  secret_data = random_password.db_password.result
}

# --- Secret Manager: SHARED_SECRET ---
resource "google_secret_manager_secret" "shared_secret" {
  secret_id = "shared-secret"

  replication {
    auto {}
  }

  depends_on = [google_project_service.enabled]
}

resource "google_secret_manager_secret_version" "shared_secret" {
  secret      = google_secret_manager_secret.shared_secret.id
  secret_data = random_password.shared_secret.result
}
