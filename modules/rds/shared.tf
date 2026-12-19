locals {
  aurora_engines = {
    postgres = "aurora-postgresql"
    mysql    = "aurora-mysql"
  }

  engine = var.use_aurora ? local.aurora_engines[var.engine] : var.engine
  port   = var.engine == "postgres" ? 5432 : 3306

  instance_class = coalesce(
    var.instance_class,
    var.use_aurora ? "db.t4g.medium" : "db.t4g.micro"
  )

  default_families = {
    postgres          = "postgres16"
    mysql             = "mysql8.4"
    aurora-postgresql = "aurora-postgresql16"
    aurora-mysql      = "aurora-mysql8.0"
  }

  family_filter = var.engine_version == null ? local.default_families[local.engine] : null
}
data "aws_rds_engine_version" "selected" {
  engine                 = local.engine
  version                = var.engine_version
  parameter_group_family = local.family_filter
  latest                 = true
}
resource "aws_db_subnet_group" "main" {
  name        = "${var.identifier}-subnet-group"
  description = "Private subnet group for ${var.identifier}"
  subnet_ids  = var.subnet_ids

  tags = {
    Name = "${var.identifier}-subnet-group"
  }
}
resource "aws_security_group" "main" {
  name        = "${var.identifier}-sg"
  description = "Security group for ${var.identifier}"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.identifier}-sg"
  }
}
resource "aws_vpc_security_group_ingress_rule" "database" {
  count = length(var.allowed_security_group_ids)

  security_group_id            = aws_security_group.main.id
  referenced_security_group_id = var.allowed_security_group_ids[count.index]

  ip_protocol = "tcp"
  from_port   = local.port
  to_port     = local.port

  description = "Allow database access from trusted security group"
}
locals {
  db_parameters = merge(
    {
      max_connections = tostring(var.max_connections)
    },
    var.engine == "postgres" ? {
      log_statement = var.postgres_parameters.log_statement
      work_mem      = tostring(var.postgres_parameters.work_mem)
    } : {}
  )
}
resource "aws_db_parameter_group" "main" {
  name_prefix = "${var.identifier}-pg-"
  family      = data.aws_rds_engine_version.selected.parameter_group_family
  description = "Database parameter group for ${var.identifier}"

  dynamic "parameter" {
    for_each = local.db_parameters

    content {
      name  = parameter.key
      value = parameter.value

      apply_method = (
        var.engine == "postgres" && parameter.key == "max_connections"
        ? "pending-reboot"
        : "immediate"
      )
    }
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "${var.identifier}-pg"
  }
}
