terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }

    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }

    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region = "eu-central-1"
}

variable "state_bucket_name" {
  description = "Globally unique name for the Terraform state bucket"
  type        = string
}

module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = var.state_bucket_name
  table_name  = "lesson-8-9-terraform-locks"
}

module "vpc" {
  source             = "./modules/vpc"
  vpc_name           = "lesson-8-9-vpc"
  vpc_cidr_block     = "10.0.0.0/16"
  public_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets    = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
  availability_zones = ["eu-central-1a", "eu-central-1b", "eu-central-1c"]
}

module "ecr" {
  source       = "./modules/ecr"
  ecr_name     = "lesson-8-9-ecr"
  scan_on_push = true
}
variable "kubectl_cidr" {
  description = "Public IPv4 CIDR allowed to reach the EKS API"
  type        = string
}

module "eks" {
  source             = "./modules/eks"
  cluster_name       = "lesson-8-9-eks"
  private_subnet_ids = module.vpc.private_subnet_ids
  kubectl_cidr       = var.kubectl_cidr

  depends_on = [module.vpc]
}

module "jenkins" {
  source        = "./modules/jenkins"
  namespace     = "jenkins"
  release_name  = "jenkins"
  chart_version = "5.15.8"
  storage_size  = "10Gi"

  depends_on = [module.eks]
}
module "argo_cd" {
  source          = "./modules/argo_cd"
  namespace       = "argocd"
  release_name    = "argocd"
  chart_version   = "10.20.9"
  repo_url        = "https://github.com/kutsarvasya/django-gitops.git"
  target_revision = "main"
  chart_path      = "charts/django-app"
  app_namespace   = "django-app"

  depends_on = [module.eks]
}