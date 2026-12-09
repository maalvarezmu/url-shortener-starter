# Acceso del evaluador (seccion 5 del README, obligatorio).
# Exactamente DOS roles, ni uno mas:
#   - roles/viewer                              -> leer la configuracion y el state
#   - roles/resourcemanager.projectDeleter      -> borrar el proyecto al terminar
#
# NO se le concede ningun otro rol, ni acceso a leer secretos.

resource "google_project_iam_member" "evaluator_viewer" {
  project = var.project_id
  role    = "roles/viewer"
  member  = var.evaluator_account
}

resource "google_project_iam_member" "evaluator_deleter" {
  project = var.project_id
  role    = "roles/resourcemanager.projectDeleter"
  member  = var.evaluator_account
}
