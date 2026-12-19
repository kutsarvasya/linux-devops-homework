variable "namespace" {
  description = "Kubernetes namespace for monitoring"
  type        = string
  default     = "monitoring"
  nullable    = false
}

variable "release_name" {
  description = "Helm release name for kube-prometheus-stack"
  type        = string
  default     = "monitoring"
  nullable    = false
}

variable "chart_version" {
  description = "Version of the kube-prometheus-stack Helm chart"
  type        = string
  nullable    = false
}

variable "prometheus_retention" {
  description = "Retention period for Prometheus metrics"
  type        = string
  default     = "24h"
  nullable    = false
}

variable "grafana_service_port" {
  description = "Internal Kubernetes service port for Grafana"
  type        = number
  default     = 80
  nullable    = false

  validation {
    condition = (
      var.grafana_service_port >= 1 &&
      var.grafana_service_port <= 65535 &&
      floor(var.grafana_service_port) == var.grafana_service_port
    )
    error_message = "Provide a valid TCP port."
  }
}