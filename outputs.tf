output "vpc_id" {
  description = "ID of the created VPC"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of private subnets"
  value       = module.vpc.private_subnet_ids
}
output "ecr_repository_url" {
  description = "URL of the ECR repository"
  value       = module.ecr.repository_url
}

output "ecr_repository_arn" {
  description = "ARN of the ECR repository"
  value       = module.ecr.repository_arn
}
output "eks_cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "Kubernetes API endpoint"
  value       = module.eks.cluster_endpoint
}

output "eks_cluster_security_group_id" {
  description = "Security group ID of the EKS cluster"
  value       = module.eks.cluster_security_group_id
}

output "eks_update_kubeconfig_command" {
  description = "Command to configure kubectl access"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name} --alias ${module.eks.cluster_name}"
}
output "db_address" {
  description = "PostgreSQL database hostname"
  value       = module.rds.address
}

output "db_port" {
  description = "PostgreSQL database port"
  value       = module.rds.port
}

output "db_name" {
  description = "Name of the application database"
  value       = module.rds.db_name
}

output "db_security_group_id" {
  description = "Security group ID of the database"
  value       = module.rds.security_group_id
}

output "db_master_user_secret_arn" {
  description = "ARN of the database credentials in AWS Secrets Manager"
  value       = module.rds.master_user_secret_arn
}
output "jenkins_url" {
  description = "Jenkins URL after port forwarding"
  value       = module.jenkins.jenkins_url
}

output "jenkins_namespace" {
  description = "Jenkins Kubernetes namespace"
  value       = module.jenkins.jenkins_namespace
}

output "jenkins_port_forward" {
  description = "Command to access Jenkins locally"
  value       = module.jenkins.jenkins_port_forward
}

output "jenkins_admin_password_command" {
  description = "Command to retrieve the Jenkins admin password"
  value       = module.jenkins.jenkins_admin_password_command
}

output "jenkins_agent_role_arn" {
  description = "IAM role ARN of Jenkins build agents"
  value       = aws_iam_role.jenkins_agent.arn
}
output "argocd_url" {
  description = "Argo CD URL after port forwarding"
  value       = module.argo_cd.argocd_url
}

output "argocd_namespace" {
  description = "Argo CD Kubernetes namespace"
  value       = module.argo_cd.argocd_namespace
}

output "argocd_port_forward" {
  description = "Command to access Argo CD locally"
  value       = module.argo_cd.argocd_port_forward
}

output "argocd_admin_password_command" {
  description = "Command to retrieve the initial Argo CD admin password"
  value       = module.argo_cd.argocd_admin_password_command
}
output "monitoring_namespace" {
  description = "Kubernetes namespace for monitoring"
  value       = module.monitoring.namespace
}

output "grafana_url" {
  description = "Local Grafana URL after port forwarding"
  value       = "http://localhost:3000"
}

output "grafana_port_forward" {
  description = "Command to access Grafana on the local machine"
  value = format(
    "kubectl --context %s -n %s port-forward svc/%s 3000:%d",
    module.eks.cluster_name,
    module.monitoring.namespace,
    module.monitoring.grafana_service_name,
    module.monitoring.grafana_service_port
  )
}