locals {
  vpc_prefix = try(tonumber(split("/", var.vpc_cidr_block)[1]), -1)

  subnets = [
    for cidr in concat(var.public_subnets, var.private_subnets) : {
      cidr    = cidr
      address = split("/", cidr)[0]
      prefix  = try(tonumber(split("/", cidr)[1]), -1)
    }
  ]
}

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr_block
  enable_dns_support   = true
  enable_dns_hostnames = true

  lifecycle {
    precondition {
      condition = try(
        can(cidrnetmask(var.vpc_cidr_block)) &&
        local.vpc_prefix >= 16 && local.vpc_prefix <= 28 &&
        cidrhost(var.vpc_cidr_block, 0) == split("/", var.vpc_cidr_block)[0],
        false
      )
      error_message = "Use an IPv4 network address with a /16 to /28 prefix."
    }

    precondition {
      condition = try(alltrue([
        for s in local.subnets :
        s.prefix >= local.vpc_prefix && s.prefix <= 28 &&
        cidrhost(s.cidr, 0) == s.address &&
        cidrhost("${s.address}/${local.vpc_prefix}", 0) == cidrhost(var.vpc_cidr_block, 0)
      ]), false)
      error_message = "Use valid IPv4 subnets inside the VPC with a prefix no longer than /28."
    }

    precondition {
      condition = try(alltrue([
        for i, s in local.subnets : alltrue([
          for j, other in local.subnets :
          cidrhost("${other.address}/${s.prefix}", 0) != s.address if i != j
        ])
      ]), false)
      error_message = "Subnet CIDR blocks must not overlap."
    }
  }

  tags = {
    Name = var.vpc_name
  }
}

resource "aws_subnet" "public" {
  count = length(var.public_subnets)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnets[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name                     = "${var.vpc_name}-public-${count.index + 1}"
    "kubernetes.io/role/elb" = "1"
  }
}

resource "aws_subnet" "private" {
  count = length(var.private_subnets)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.private_subnets[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name                              = "${var.vpc_name}-private-${count.index + 1}"
    "kubernetes.io/role/internal-elb" = "1"
  }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.vpc_name}-igw"
  }
}