variable "aws_region" {
  description = "AWS region for deploying infrastructure"
  type        = string
  default     = "eu-central-1"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}
variable "vpc_name" {
  description = "Name of the VPC"
  type        = string
  default     = "lesson-db-vpc"
}

variable "vpc_cidr_block" {
  description = "IPv4 CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "private_subnets" {
  description = "CIDR blocks for private database subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "availability_zones" {
  description = "Availability zones for private database subnets"
  type        = list(string)
  default     = ["eu-central-1a", "eu-central-1b"]
}
variable "identifier" {
  description = "Database instance or cluster identifier"
  type        = string
  default     = "lesson-db"
}

variable "use_aurora" {
  description = "Enable Aurora cluster deployment"
  type        = bool
  default     = false
}

variable "engine" {
  description = "Database engine: postgres or mysql"
  type        = string
  default     = "postgres"
}

variable "engine_version" {
  description = "Database engine version"
  type        = string
  default     = null
}

variable "instance_class" {
  description = "Database instance class"
  type        = string
  default     = null
}

variable "multi_az" {
  description = "Enable Multi-AZ for standard RDS"
  type        = bool
  default     = false
}

variable "allowed_security_group_ids" {
  description = "Security groups allowed to access the database"
  type        = list(string)
  default     = []
}

variable "db_name" {
  description = "Initial database name"
  type        = string
  default     = "appdb"
}

variable "master_username" {
  description = "Database master username"
  type        = string
  default     = "dbadmin"
}

variable "allocated_storage" {
  description = "Allocated storage in GiB for standard RDS"
  type        = number
  default     = 20
}
variable "max_connections" {
  description = "Maximum number of database connections"
  type        = number
  default     = 100
}

variable "postgres_parameters" {
  description = "Additional PostgreSQL configuration parameters"

  type = object({
    log_statement = optional(string, "none")
    work_mem      = optional(number, 4096)
  })

  default = {}
}
variable "deletion_protection" {
  description = "Protect the database against accidental deletion"
  type        = bool
  default     = true
}

variable "final_snapshot_identifier" {
  description = "Final snapshot identifier. If null, skip the final snapshot"
  type        = string
  default     = null
}