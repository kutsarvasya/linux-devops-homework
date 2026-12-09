terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

provider "aws" {
  region = "us-west-2"
}

variable "state_bucket_name" {
  description = "Globally unique name for the Terraform state bucket"
  type        = string
}

module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = var.state_bucket_name
  table_name  = "lesson-7-terraform-locks"
}

module "vpc" {
  source             = "./modules/vpc"
  vpc_name           = "lesson-7-vpc"
  vpc_cidr_block     = "10.0.0.0/16"
  public_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets    = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
  availability_zones = ["us-west-2a", "us-west-2b", "us-west-2c"]
}

module "ecr" {
  source       = "./modules/ecr"
  ecr_name     = "lesson-7-ecr"
  scan_on_push = true
}
variable "kubectl_cidr" {
  description = "Public IPv4 CIDR allowed to reach the EKS API"
  type        = string
}

module "eks" {
  source             = "./modules/eks"
  cluster_name       = "lesson-7-eks"
  private_subnet_ids = module.vpc.private_subnet_ids
  kubectl_cidr       = var.kubectl_cidr

  depends_on = [module.vpc]
}