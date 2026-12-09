# Salidas utiles tras el despliegue.

output "frontend_url" {
  description = "URL publica del frontend (va en ENTREGA.yaml)"
  value       = google_cloud_run_v2_service.frontend.uri
}

output "backend_url" {
  description = "URL del backend"
  value       = google_cloud_run_v2_service.backend.uri
}

output "project_id" {
  description = "ID del proyecto (va en ENTREGA.yaml)"
  value       = var.project_id
}

output "db_connection_name" {
  description = "Nombre de conexion de Cloud SQL"
  value       = google_sql_database_instance.pg.connection_name
}
