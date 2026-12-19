variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "private_subnet_ids" {
  description = "IDs of the private subnets for EKS and its worker nodes"
  type        = list(string)
}
variable "kubectl_cidr" {
  description = "Single IPv4 address allowed to reach the public EKS API"
  type        = string
  nullable    = false

  validation {
    condition     = can(cidrnetmask(var.kubectl_cidr)) && endswith(var.kubectl_cidr, "/32")
    error_message = "Use one IPv4 address with a /32 prefix."
  }
}

variable "node_group" {
  description = "EKS worker instance type and group size"
  type = object({
    instance_type = optional(string, "t3.medium")
    min_size      = optional(number, 2)
    desired_size  = optional(number, 2)
    max_size      = optional(number, 2)
  })
  default  = {}
  nullable = false

  validation {
    condition = (
      alltrue([
        for n in [var.node_group.min_size, var.node_group.desired_size, var.node_group.max_size] :
        n >= 1 && floor(n) == n
      ]) &&
      var.node_group.min_size <= var.node_group.desired_size &&
      var.node_group.desired_size <= var.node_group.max_size
    )
    error_message = "Use positive integers with min_size <= desired_size <= max_size."
  }
}
