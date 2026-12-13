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
      Project     = "lesson-db-module"
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}

module "vpc" {
  source = "./modules/vpc"

  vpc_name           = var.vpc_name
  vpc_cidr_block     = var.vpc_cidr_block
  private_subnets    = var.private_subnets
  availability_zones = var.availability_zones
}

module "rds" {
  source = "./modules/rds"

  identifier     = var.identifier
  use_aurora     = var.use_aurora
  engine         = var.engine
  engine_version = var.engine_version
  instance_class = var.instance_class
  multi_az       = var.multi_az

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  allowed_security_group_ids = var.allowed_security_group_ids

  db_name           = var.db_name
  master_username   = var.master_username
  allocated_storage = var.allocated_storage

  max_connections     = var.max_connections
  postgres_parameters = var.postgres_parameters

  deletion_protection       = var.deletion_protection
  final_snapshot_identifier = var.final_snapshot_identifier
}
