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
      Project   = var.project_name
      ManagedBy = "Terraform"
      Component = "backend"
    }
  }
}

variable "project_name" {
  description = "Project name used for backend resources"
  type        = string
  default     = "final-project"
  nullable    = false
}

variable "aws_region" {
  description = "AWS region for Terraform backend resources"
  type        = string
  default     = "eu-central-1"
  nullable    = false
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket name for Terraform state"
  type        = string
  nullable    = false
}

module "s3_backend" {
  source = "../modules/s3-backend"

  bucket_name = var.state_bucket_name
  table_name  = "${var.project_name}-terraform-locks"
}

output "state_bucket_name" {
  description = "S3 bucket name for Terraform backend"
  value       = var.state_bucket_name
}

output "state_bucket_url" {
  description = "S3 URI of the Terraform state bucket"
  value       = module.s3_backend.bucket_url
}

output "dynamodb_table_name" {
  description = "DynamoDB table used for state locking"
  value       = module.s3_backend.dynamodb_table_name
}

output "aws_region" {
  description = "AWS region of the Terraform backend"
  value       = var.aws_region
}