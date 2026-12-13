terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = "lesson-db-module"
      ManagedBy = "Terraform"
      Component = "backend"
    }
  }
}

variable "aws_region" {
  description = "AWS region for Terraform backend resources"
  type        = string
  default     = "eu-central-1"
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket name for Terraform state"
  type        = string
}

variable "lock_table_name" {
  description = "DynamoDB table name for Terraform state locking"
  type        = string
  default     = "lesson-db-terraform-locks"
}

module "s3_backend" {
  source = "../modules/s3-backend"

  bucket_name = var.state_bucket_name
  table_name  = var.lock_table_name
}

output "state_bucket_url" {
  description = "S3 URI of the Terraform state bucket"
  value       = module.s3_backend.bucket_url
}

output "dynamodb_table_name" {
  description = "DynamoDB table used for state locking"
  value       = module.s3_backend.dynamodb_table_name
}