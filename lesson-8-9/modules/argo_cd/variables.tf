variable "namespace" {
  description = "Kubernetes namespace for Argo CD"
  type        = string
  default     = "argocd"
}

variable "release_name" {
  description = "Helm release name for Argo CD"
  type        = string
  default     = "argocd"
}

variable "chart_version" {
  description = "Version of the Argo CD Helm chart"
  type        = string
}

variable "repo_url" {
  description = "Git repository containing the Django Helm chart"
  type        = string
}

variable "target_revision" {
  description = "Git branch monitored by Argo CD"
  type        = string
  default     = "main"
}

variable "chart_path" {
  description = "Path to the Django Helm chart in the Git repository"
  type        = string
  default     = "charts/django-app"
}

variable "app_namespace" {
  description = "Kubernetes namespace for the Django application"
  type        = string
  default     = "django-app"
}