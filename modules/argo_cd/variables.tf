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
variable "enable_application" {
  description = "Enable deployment of the GitOps application"
  type        = bool
  default     = false
  nullable    = false
}
variable "repo_credentials_revision" {
  description = "Use 0 for public access or a positive revision for private access"
  type        = number
  default     = 0
  nullable    = false

  validation {
    condition     = var.repo_credentials_revision >= 0 && floor(var.repo_credentials_revision) == var.repo_credentials_revision
    error_message = "Use a non-negative integer."
  }
}

variable "repo_credentials" {
  description = "Read-only GitHub credentials for Argo CD"

  type = object({
    username = string
    token    = string
  })

  default   = null
  sensitive = true
  ephemeral = true

  validation {
    condition = var.repo_credentials_revision == 0 || try(
      trimspace(var.repo_credentials.username) != "" &&
      trimspace(var.repo_credentials.token) != "",
      false
    )
    error_message = "Private access requires a GitHub username and a read-only token."
  }
}