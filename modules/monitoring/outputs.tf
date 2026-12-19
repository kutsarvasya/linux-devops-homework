output "namespace" {
  description = "Namespace of the monitoring stack"
  value       = helm_release.monitoring.namespace
}

output "grafana_service_name" {
  description = "Grafana service name from Helm values"
  value       = yamldecode(file("${path.module}/values.yaml")).grafana.fullnameOverride
}

output "grafana_service_port" {
  description = "Internal port of the Grafana service"
  value       = var.grafana_service_port
}