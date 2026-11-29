variable "vpc_name" {
  description = "Name used to tag the VPC and its resources"
  type        = string
}

variable "vpc_cidr_block" {
  description = "IPv4 CIDR block for the VPC"
  type        = string
}

variable "public_subnets" {
  description = "IPv4 CIDR blocks for public subnets"
  type        = list(string)
}

variable "private_subnets" {
  description = "IPv4 CIDR blocks for private subnets"
  type        = list(string)
}

variable "availability_zones" {
  description = "Availability zones in the same order as the subnet lists"
  type        = list(string)
}