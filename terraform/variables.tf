# Variables de entrada. Los valores reales van en terraform.tfvars.

variable "project_id" {
  description = "ID del proyecto de Google Cloud"
  type        = string
}

variable "region" {
  description = "Region donde se despliega todo"
  type        = string
  default     = "us-central1"
}

variable "evaluator_account" {
  description = "Cuenta del evaluador a la que se le concede acceso (formato user:correo)"
  type        = string
  default     = "user:vdrestrepot@unal.edu.co"
}

variable "db_tier" {
  description = "Tamano de la instancia de Cloud SQL (el mas pequeno para un ejercicio)"
  type        = string
  default     = "db-f1-micro"
}
