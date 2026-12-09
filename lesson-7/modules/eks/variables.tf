variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "private_subnet_ids" {
  description = "IDs of the private subnets for EKS and its worker nodes"
  type        = list(string)
}
variable "kubectl_cidr" {
  description = "Public IPv4 CIDR allowed to reach the EKS API"
  type        = string
}
