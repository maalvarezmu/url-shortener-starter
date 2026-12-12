resource "google_sql_database_instance" "pg" {
  name             = "url-shortener-db"
  database_version = "POSTGRES_15"
  region           = var.region

  settings {
    tier = var.db_tier

    ip_configuration {
      ipv4_enabled = true
    }

    backup_configuration {
      enabled = false 
    }
  }

  deletion_protection = false

  depends_on = [google_project_service.enabled]
}

resource "google_sql_database" "shortener" {
  name     = "shortener"
  instance = google_sql_database_instance.pg.name
}

resource "google_sql_user" "shortener" {
  name     = "shortener"
  instance = google_sql_database_instance.pg.name
  password = random_password.db_password.result
}
