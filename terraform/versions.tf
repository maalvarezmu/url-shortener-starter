# Versiones de Terraform y del proveedor de Google Cloud.
# Fijamos rangos para que el despliegue sea reproducible.

terraform {
  required_version = ">= 1.9"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }

  # El state se guarda en el bucket de GCS que creaste a mano (paso manual 2).
  # El nombre del bucket no puede venir de una variable: va literal aquí.
  backend "gcs" {
    bucket = "url-shortener-mateo-2026-tfstate"
    prefix = "terraform/state"
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}
