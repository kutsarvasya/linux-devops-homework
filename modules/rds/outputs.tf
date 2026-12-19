output "address" {
  description = "Database hostname without port"

  value = (
    var.use_aurora
    ? aws_rds_cluster.main[0].endpoint
    : aws_db_instance.main[0].address
  )
}

output "port" {
  description = "Database connection port"
  value       = local.port
}

output "db_name" {
  description = "Name of the initial database"
  value       = var.db_name
}

output "engine" {
  description = "Selected database engine"
  value       = local.engine
}

output "engine_version" {
  description = "Selected database engine version"
  value       = data.aws_rds_engine_version.selected.version_actual
}

output "instance_class" {
  description = "Database instance class"
  value       = local.instance_class
}

output "security_group_id" {
  description = "ID of the database security group"
  value       = aws_security_group.main.id
}

output "subnet_group_name" {
  description = "Name of the database subnet group"
  value       = aws_db_subnet_group.main.name
}

output "parameter_group_name" {
  description = "Name of the database parameter group"
  value       = aws_db_parameter_group.main.name
}

output "master_user_secret_arn" {
  description = "ARN of the Secrets Manager secret containing database credentials"

  value = (
    var.use_aurora
    ? aws_rds_cluster.main[0].master_user_secret[0].secret_arn
    : aws_db_instance.main[0].master_user_secret[0].secret_arn
  )
}