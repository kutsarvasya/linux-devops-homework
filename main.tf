module "vpc" {
  source = "./modules/vpc"

  vpc_name           = "${local.name_prefix}-vpc"
  vpc_cidr_block     = var.vpc_cidr_block
  public_subnets     = var.public_subnets
  private_subnets    = var.private_subnets
  availability_zones = var.availability_zones
}
module "ecr" {
  source = "./modules/ecr"

  ecr_name = "${local.name_prefix}-ecr"

  force_delete = var.environment == "dev"
}
module "eks" {
  source = "./modules/eks"

  cluster_name       = "${local.name_prefix}-eks"
  private_subnet_ids = module.vpc.private_subnet_ids
  kubectl_cidr       = var.kubectl_cidr
  node_group         = var.eks_node_group

  depends_on = [module.vpc]
}
module "rds" {
  source = "./modules/rds"

  identifier = "${local.name_prefix}-db"
  engine     = "postgres"
  use_aurora = false

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  allowed_security_group_ids = [
    module.eks.cluster_security_group_id
  ]

  db_name                 = var.db_config.db_name
  instance_class          = var.db_config.instance_class
  allocated_storage       = var.db_config.allocated_storage
  storage_type            = var.db_config.storage_type
  backup_retention_period = var.db_config.backup_retention_period
  multi_az                = var.db_config.multi_az

  deletion_protection = local.db_deletion_protection
}
module "jenkins" {
  source        = "./modules/jenkins"
  chart_version = "5.15.8"

  depends_on = [module.eks]
}
module "argo_cd" {
  source        = "./modules/argo_cd"
  chart_version = "10.20.9"

  repo_url                  = var.gitops.repo_url
  target_revision           = var.gitops.target_revision
  chart_path                = var.gitops.chart_path
  enable_application        = var.gitops.enable_application
  repo_credentials_revision = var.gitops.credentials_revision
  repo_credentials          = var.gitops_credentials

  depends_on = [module.eks]
}
module "monitoring" {
  source        = "./modules/monitoring"
  chart_version = "96.9.0"

  depends_on = [module.eks]
}