locals {
  name_prefix = "${var.project_name}-${var.environment}"

  db_deletion_protection = var.environment == "prod"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}