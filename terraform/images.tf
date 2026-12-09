# Construccion de las imagenes de contenedor SIN Dockerfile, usando buildpacks.
# Terraform invoca 'gcloud builds submit --pack', que construye con los buildpacks
# de Google a partir del codigo Python y el Procfile de cada servicio, y sube la
# imagen a Artifact Registry. Tu nunca escribes un Dockerfile.

# Repositorio de Artifact Registry donde viven las imagenes.
resource "google_artifact_registry_repository" "repo" {
  location      = var.region
  repository_id = "app-images"
  format        = "DOCKER"

  depends_on = [google_project_service.enabled]
}

locals {
  # Ruta base de las imagenes en Artifact Registry.
  registry_base = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.repo.repository_id}"

  backend_image  = "${local.registry_base}/backend:latest"
  frontend_image = "${local.registry_base}/frontend:latest"

  # Rutas al codigo fuente de cada servicio (relativas a la carpeta terraform/).
  backend_src  = "${path.module}/../app/backend"
  frontend_src = "${path.module}/../app/frontend"
}

# Hash del contenido del backend: si cambia el codigo, se reconstruye la imagen.
data "archive_file" "backend_src" {
  type        = "zip"
  source_dir  = local.backend_src
  output_path = "${path.module}/.build/backend-src.zip"
  excludes    = ["tests", "__pycache__"]
}

data "archive_file" "frontend_src" {
  type        = "zip"
  source_dir  = local.frontend_src
  output_path = "${path.module}/.build/frontend-src.zip"
  excludes    = ["tests", "__pycache__"]
}

# Construccion de la imagen del backend con buildpacks.
resource "null_resource" "build_backend" {
  triggers = {
    src_hash = data.archive_file.backend_src.output_sha
    image    = local.backend_image
  }

  provisioner "local-exec" {
    command = "gcloud builds submit ${local.backend_src} --pack image=${local.backend_image} --project ${var.project_id}"
  }

  depends_on = [
    google_artifact_registry_repository.repo,
    google_project_service.enabled,
  ]
}

# Construccion de la imagen del frontend con buildpacks.
resource "null_resource" "build_frontend" {
  triggers = {
    src_hash = data.archive_file.frontend_src.output_sha
    image    = local.frontend_image
  }

  provisioner "local-exec" {
    command = "gcloud builds submit ${local.frontend_src} --pack image=${local.frontend_image} --project ${var.project_id}"
  }

  depends_on = [
    google_artifact_registry_repository.repo,
    google_project_service.enabled,
  ]
}
