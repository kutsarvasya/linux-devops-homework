resource "aws_rds_cluster" "main" {
  count = var.use_aurora ? 1 : 0

  cluster_identifier = var.identifier
  engine             = local.engine
  engine_version     = data.aws_rds_engine_version.selected.version_actual

  database_name   = var.db_name
  master_username = var.master_username
  port            = local.port

  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.main.id]

  storage_encrypted       = true
  backup_retention_period = var.backup_retention_period

  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = var.final_snapshot_identifier == null
  final_snapshot_identifier = var.final_snapshot_identifier

  tags = {
    Name = var.identifier
  }
}

resource "aws_rds_cluster_instance" "writer" {
  count = var.use_aurora ? 1 : 0

  identifier         = "${var.identifier}-writer"
  cluster_identifier = aws_rds_cluster.main[count.index].id

  engine         = aws_rds_cluster.main[count.index].engine
  engine_version = aws_rds_cluster.main[count.index].engine_version
  instance_class = local.instance_class

  db_subnet_group_name    = aws_db_subnet_group.main.name
  db_parameter_group_name = aws_db_parameter_group.main.name

  publicly_accessible        = false
  auto_minor_version_upgrade = true

  tags = {
    Name = "${var.identifier}-writer"
  }
}