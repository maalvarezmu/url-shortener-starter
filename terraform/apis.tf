locals {
  required_apis = [
    "run.googleapis.com",             
    "cloudbuild.googleapis.com",      
    "artifactregistry.googleapis.com", 
    "sqladmin.googleapis.com",        
    "secretmanager.googleapis.com",   
    "compute.googleapis.com",         
  ]
}

resource "google_project_service" "enabled" {
  for_each = toset(local.required_apis)

  service = each.value

  disable_on_destroy = false
}
