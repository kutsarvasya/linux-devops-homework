output "jenkins_url" {
  description = "Jenkins URL after port forwarding"
  value       = "http://localhost:8080"
}

output "jenkins_namespace" {
  description = "Jenkins Kubernetes namespace"
  value       = helm_release.jenkins.namespace
}

output "jenkins_port_forward" {
  description = "Command to access Jenkins locally"
  value       = "kubectl -n ${var.namespace} port-forward svc/${var.release_name} 8080:8080"
}

output "jenkins_admin_password_command" {
  description = "Command to retrieve the Jenkins admin password"
  value       = "kubectl -n ${var.namespace} get secret ${var.release_name} -o jsonpath='{.data.jenkins-admin-password}' | base64 --decode"
}