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
