variable "identifier" {
  description = "Unique identifier for the database instance or cluster"
  type        = string
  default     = "lesson-db"

  validation {
    condition = (
      can(regex("^[a-z][a-z0-9-]*$", var.identifier)) &&
      length(var.identifier) <= 50 &&
      !endswith(var.identifier, "-") &&
      !strcontains(var.identifier, "--")
    )
    error_message = "Identifier must start with a lowercase letter, contain only lowercase letters, numbers and hyphens, and must not end with a hyphen or contain consecutive hyphens."
  }
}

variable "use_aurora" {
  description = "Create an Aurora cluster instead of a standard RDS instance"
  type        = bool
  default     = false
}

variable "engine" {
  description = "Database engine: postgres or mysql"
  type        = string
  default     = "postgres"

  validation {
    condition     = contains(["postgres", "mysql"], var.engine)
    error_message = "Engine must be either postgres or mysql."
  }
}

variable "engine_version" {
  description = "Database engine version. If null, select a compatible version automatically"
  type        = string
  default     = null
}

variable "instance_class" {
  description = "Database instance class. If null, select a default based on the deployment type"
  type        = string
  default     = null

  validation {
    condition     = var.instance_class == null || can(regex("^db\\.[a-z0-9]+\\.[a-z0-9]+$", var.instance_class))
    error_message = "Instance class must follow the AWS format, for example db.t4g.micro."
  }
}

variable "multi_az" {
  description = "Enable Multi-AZ deployment for a standard RDS instance"
  type        = bool
  default     = false
}
variable "vpc_id" {
  description = "ID of the VPC hosting the database"
  type        = string
  nullable    = false
}

variable "subnet_ids" {
  description = "Private subnet IDs in at least two availability zones"
  type        = list(string)
  nullable    = false

  validation {
    condition     = length(var.subnet_ids) >= 2 && length(distinct(var.subnet_ids)) == length(var.subnet_ids)
    error_message = "Provide at least two subnet IDs without duplicates."
  }
}

variable "allowed_security_group_ids" {
  description = "Client security groups allowed to connect to the database"
  type        = list(string)
  default     = []
  nullable    = false
}
variable "db_name" {
  description = "Name of the initial database"
  type        = string
  default     = "appdb"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,62}$", var.db_name))
    error_message = "Use 1 to 63 lowercase letters or digits, starting with a letter."
  }
}

variable "master_username" {
  description = "Database administrator username"
  type        = string
  default     = "dbadmin"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,15}$", var.master_username))
    error_message = "Use 1 to 16 lowercase letters or digits, starting with a letter."
  }
}

variable "allocated_storage" {
  description = "Initial storage in GiB for standard RDS only"
  type        = number
  default     = 20
  nullable    = false

  validation {
    condition     = var.allocated_storage >= 20 && floor(var.allocated_storage) == var.allocated_storage
    error_message = "Storage must be a whole number of GiB, at least 20."
  }
}
variable "max_connections" {
  description = "Maximum concurrent database connections"
  type        = number
  default     = 100
  nullable    = false

  validation {
    condition     = var.max_connections >= 1 && floor(var.max_connections) == var.max_connections
    error_message = "max_connections must be a positive integer."
  }
}

variable "postgres_parameters" {
  description = "PostgreSQL-specific settings, including work_mem in KiB"
  type = object({
    log_statement = optional(string, "none")
    work_mem      = optional(number, 4096)
  })
  default  = {}
  nullable = false

  validation {
    condition     = contains(["none", "ddl", "mod", "all"], var.postgres_parameters.log_statement)
    error_message = "log_statement must be none, ddl, mod or all."
  }

  validation {
    condition     = var.postgres_parameters.work_mem >= 64 && floor(var.postgres_parameters.work_mem) == var.postgres_parameters.work_mem
    error_message = "work_mem must be an integer of at least 64 KiB."
  }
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
variable "backup_retention_period" {
  description = "Number of days to retain automated database backups"
  type        = number
  default     = 7
  nullable    = false

  validation {
    condition = (
      floor(var.backup_retention_period) == var.backup_retention_period &&
      var.backup_retention_period >= (var.use_aurora ? 1 : 0) &&
      var.backup_retention_period <= 35
    )
    error_message = "Backup retention must be 0-35 days for RDS or 1-35 days for Aurora."
  }
}

variable "storage_type" {
  description = "General Purpose SSD storage type for standard RDS"
  type        = string
  default     = "gp3"
  nullable    = false

  validation {
    condition     = contains(["gp2", "gp3"], var.storage_type)
    error_message = "Storage type must be either gp2 or gp3."
  }
}