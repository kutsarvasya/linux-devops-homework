output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = aws_eks_cluster.main.name
}
output "cluster_endpoint" {
  description = "URL of the Kubernetes API server"
  value       = aws_eks_cluster.main.endpoint
}
output "cluster_certificate_authority_data" {
  description = "Base64 encoded certificate authority data for EKS"
  value       = aws_eks_cluster.main.certificate_authority[0].data
}
output "cluster_arn" {
  description = "ARN of the EKS cluster"
  value       = aws_eks_cluster.main.arn
}