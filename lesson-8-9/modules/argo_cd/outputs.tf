output "argocd_url" {
  description = "Argo CD URL after port forwarding"
  value       = "https://localhost:8443"
}

output "argocd_namespace" {
  description = "Argo CD Kubernetes namespace"
  value       = helm_release.argocd.namespace
}

output "argocd_port_forward" {
  description = "Command to access Argo CD locally"
  value       = "kubectl -n ${var.namespace} port-forward svc/${var.release_name}-server 8443:443"
}

output "argocd_admin_password_command" {
  description = "Command to retrieve the initial Argo CD admin password"
  value       = "kubectl -n ${var.namespace} get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 --decode"
}