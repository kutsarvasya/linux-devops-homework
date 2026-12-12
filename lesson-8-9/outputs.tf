output "state_bucket_url" {
  value = module.s3_backend.bucket_url
}

output "dynamodb_table_name" {
  value = module.s3_backend.dynamodb_table_name
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "public_subnet_ids" {
  value = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  value = module.vpc.private_subnet_ids
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}
output "eks_cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}
output "eks_cluster_endpoint" {
  description = "URL of the EKS Kubernetes API server"
  value       = module.eks.cluster_endpoint
}
output "jenkins_url" {
  value = module.jenkins.jenkins_url
}

output "jenkins_namespace" {
  value = module.jenkins.jenkins_namespace
}

output "jenkins_port_forward" {
  value = module.jenkins.jenkins_port_forward
}

output "jenkins_admin_password_command" {
  value = module.jenkins.jenkins_admin_password_command
}
output "argocd_url" {
  value = module.argo_cd.argocd_url
}

output "argocd_namespace" {
  value = module.argo_cd.argocd_namespace
}

output "argocd_port_forward" {
  value = module.argo_cd.argocd_port_forward
}

output "argocd_admin_password_command" {
  value = module.argo_cd.argocd_admin_password_command
}