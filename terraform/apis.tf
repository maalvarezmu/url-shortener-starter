# Habilitacion de las APIs de Google Cloud que necesita el proyecto.
# Esto tambien es Terraform (el unico paso manual era crear el proyecto y el bucket).

locals {
  required_apis = [
    "run.googleapis.com",             # Cloud Run
    "cloudbuild.googleapis.com",      # Cloud Build (construye las imagenes con buildpacks)
    "artifactregistry.googleapis.com", # Artifact Registry (guarda las imagenes)
    "sqladmin.googleapis.com",        # Cloud SQL
    "secretmanager.googleapis.com",   # Secret Manager
    "compute.googleapis.com",         # Requerido por varias de las anteriores
  ]
}

resource "google_project_service" "enabled" {
  for_each = toset(local.required_apis)

  service = each.value

  # No deshabilitar las APIs al destruir: evita errores de dependencias.
  disable_on_destroy = false
}
