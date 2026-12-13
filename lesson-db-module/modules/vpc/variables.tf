variable "vpc_name" {
  description = "Name of the VPC"
  type        = string
  default     = "lesson-db-vpc"
}

variable "vpc_cidr_block" {
  description = "IPv4 CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "private_subnets" {
  description = "CIDR blocks for private database subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]

  validation {
    condition     = length(distinct(var.private_subnets)) >= 2
    error_message = "At least two distinct private subnets are required."
  }
}

variable "availability_zones" {
  description = "Availability zones for private database subnets"
  type        = list(string)
  default     = ["eu-central-1a", "eu-central-1b"]

  validation {
    condition = (
      length(distinct(var.availability_zones)) >= 2 &&
      length(var.availability_zones) == length(var.private_subnets)
    )
    error_message = "Provide at least two distinct availability zones and one zone per subnet."
  }
}
