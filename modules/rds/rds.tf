resource "aws_db_instance" "main" {
  count = var.use_aurora ? 0 : 1

  identifier     = var.identifier
  engine         = local.engine
  engine_version = data.aws_rds_engine_version.selected.version_actual
  instance_class = local.instance_class

  db_name  = var.db_name
  username = var.master_username
  port     = local.port

  manage_master_user_password = true

  allocated_storage = var.allocated_storage
  storage_type      = var.storage_type
  storage_encrypted = true

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.main.id]
  parameter_group_name   = aws_db_parameter_group.main.name

  publicly_accessible = false
  multi_az            = var.multi_az

  backup_retention_period    = var.backup_retention_period
  auto_minor_version_upgrade = true

  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = var.final_snapshot_identifier == null
  final_snapshot_identifier = var.final_snapshot_identifier
  delete_automated_backups  = true

  tags = {
    Name = var.identifier
  }
}