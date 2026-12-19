variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
  nullable    = false

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "Environment must be either dev or prod."
  }
}
variable "project_name" {
  description = "Project name used as a resource name prefix"
  type        = string
  default     = "final-project"
  nullable    = false

  validation {
    condition = (
      can(regex("^[a-z][a-z0-9-]*$", var.project_name)) &&
      length(var.project_name) <= 24 &&
      !endswith(var.project_name, "-") &&
      !strcontains(var.project_name, "--")
    )
    error_message = "Project name must contain up to 24 lowercase letters, digits or hyphens, starting with a letter and without consecutive or trailing hyphens."
  }
}

variable "aws_region" {
  description = "AWS region for infrastructure deployment"
  type        = string
  default     = "eu-central-1"
  nullable    = false
}
variable "vpc_cidr_block" {
  description = "IPv4 CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
  nullable    = false

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr_block))
    error_message = "Provide a valid IPv4 CIDR block."
  }
}

variable "public_subnets" {
  description = "IPv4 CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
  nullable    = false
}

variable "private_subnets" {
  description = "IPv4 CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
  nullable    = false
}

variable "availability_zones" {
  description = "Availability zones for public and private subnets"
  type        = list(string)
  default     = ["eu-central-1a", "eu-central-1b"]
  nullable    = false

  validation {
    condition = (
      length(var.availability_zones) >= 2 &&
      length(distinct(var.availability_zones)) == length(var.availability_zones) &&
      length(var.availability_zones) == length(var.public_subnets) &&
      length(var.availability_zones) == length(var.private_subnets) &&
      alltrue([
        for az in var.availability_zones :
        startswith(az, var.aws_region)
      ])
    )
    error_message = "Provide at least two distinct availability zones in the selected region and matching subnet counts."
  }
}
variable "kubectl_cidr" {
  description = "Public IPv4 address allowed to access the EKS API"
  type        = string
  nullable    = false

  validation {
    condition     = can(cidrnetmask(var.kubectl_cidr)) && endswith(var.kubectl_cidr, "/32")
    error_message = "Provide a valid IPv4 address with a /32 prefix."
  }
}

variable "eks_node_group" {
  description = "Configuration of the EKS managed worker nodes"

  type = object({
    instance_type = optional(string)
    min_size      = optional(number)
    desired_size  = optional(number)
    max_size      = optional(number)
  })

  default  = {}
  nullable = false
}
variable "db_config" {
  description = "PostgreSQL settings for Django"

  type = object({
    db_name                 = optional(string)
    instance_class          = optional(string)
    allocated_storage       = optional(number)
    storage_type            = optional(string)
    backup_retention_period = optional(number)
    multi_az                = optional(bool, false)
  })

  default  = {}
  nullable = false
}
variable "gitops" {
  description = "GitOps repository and Argo CD deployment settings"

  type = object({
    repo_url             = optional(string, "https://github.com/kutsarvasya/django-gitops.git")
    target_revision      = optional(string, "final-project")
    chart_path           = optional(string, "charts/django-app")
    enable_application   = optional(bool, false)
    credentials_revision = optional(number, 0)
  })

  default  = {}
  nullable = false
}

variable "gitops_credentials" {
  description = "Optional read-only GitHub credentials for Argo CD"

  type = object({
    username = string
    token    = string
  })

  default   = null
  sensitive = true
  ephemeral = true
}