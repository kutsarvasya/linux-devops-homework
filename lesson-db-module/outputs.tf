output "vpc_id" {
  description = "ID of the created VPC"
  value       = module.vpc.vpc_id
}

output "private_subnet_ids" {
  description = "IDs of private database subnets"
  value       = module.vpc.private_subnet_ids
}

output "db_address" {
  description = "Database connection hostname"
  value       = module.rds.address
}

output "db_port" {
  description = "Database connection port"
  value       = module.rds.port
}

output "db_name" {
  description = "Name of the database"
  value       = module.rds.db_name
}

output "db_engine" {
  description = "Selected database engine"
  value       = module.rds.engine
}

output "db_engine_version" {
  description = "Selected database engine version"
  value       = module.rds.engine_version
}

output "db_instance_class" {
  description = "Database instance class"
  value       = module.rds.instance_class
}

output "db_security_group_id" {
  description = "Database security group ID"
  value       = module.rds.security_group_id
}

output "db_subnet_group_name" {
  description = "Database subnet group name"
  value       = module.rds.subnet_group_name
}

output "db_parameter_group_name" {
  description = "Database parameter group name"
  value       = module.rds.parameter_group_name
}

output "db_master_user_secret_arn" {
  description = "ARN of the database credentials in AWS Secrets Manager"
  value       = module.rds.master_user_secret_arn
}