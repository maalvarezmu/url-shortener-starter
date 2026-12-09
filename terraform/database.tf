# Base de datos: Cloud SQL PostgreSQL, el tamano mas pequeno posible.

resource "google_sql_database_instance" "pg" {
  name             = "url-shortener-db"
  database_version = "POSTGRES_15"
  region           = var.region

  settings {
    tier = var.db_tier

    # IP publica desactivada no es posible sin VPC; para simplificar dejamos
    # IP publica pero el acceso real va por el conector de Cloud Run (socket).
    ip_configuration {
      ipv4_enabled = true
    }

    backup_configuration {
      enabled = false # es un ejercicio; sin backups para abaratar
    }
  }

  # Permite que 'terraform destroy' borre la instancia sin proteccion extra.
  deletion_protection = false

  depends_on = [google_project_service.enabled]
}

# Base de datos dentro de la instancia.
resource "google_sql_database" "shortener" {
  name     = "shortener"
  instance = google_sql_database_instance.pg.name
}

# Usuario de la base de datos; la contrasena viene del secreto generado.
resource "google_sql_user" "shortener" {
  name     = "shortener"
  instance = google_sql_database_instance.pg.name
  password = random_password.db_password.result
}
