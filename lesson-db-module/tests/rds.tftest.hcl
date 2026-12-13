mock_provider "aws" {}

variables {
  vpc_id     = "vpc-0123456789abcdef0"
  subnet_ids = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
}

run "rds_postgres" {
  command = plan

  module {
    source = "./modules/rds"
  }

  variables {
    engine     = "postgres"
    use_aurora = false
  }

  assert {
    condition = (
      length(aws_db_instance.main) == 1 &&
      length(aws_rds_cluster.main) == 0 &&
      length(aws_rds_cluster_instance.writer) == 0 &&
      aws_db_instance.main[0].engine == "postgres" &&
      aws_db_instance.main[0].port == 5432
    )
    error_message = "Unexpected rds_postgres configuration."
  }
}

run "rds_mysql" {
  command = plan

  module {
    source = "./modules/rds"
  }

  variables {
    engine     = "mysql"
    use_aurora = false
  }

  assert {
    condition = (
      length(aws_db_instance.main) == 1 &&
      length(aws_rds_cluster.main) == 0 &&
      length(aws_rds_cluster_instance.writer) == 0 &&
      aws_db_instance.main[0].engine == "mysql" &&
      aws_db_instance.main[0].port == 3306
    )
    error_message = "Unexpected rds_mysql configuration."
  }
}

run "aurora_postgres" {
  command = plan

  module {
    source = "./modules/rds"
  }

  variables {
    engine     = "postgres"
    use_aurora = true
  }

  assert {
    condition = (
      length(aws_db_instance.main) == 0 &&
      length(aws_rds_cluster.main) == 1 &&
      length(aws_rds_cluster_instance.writer) == 1 &&
      aws_rds_cluster.main[0].engine == "aurora-postgresql" &&
      aws_rds_cluster.main[0].port == 5432
    )
    error_message = "Unexpected aurora_postgres configuration."
  }
}

run "aurora_mysql" {
  command = plan

  module {
    source = "./modules/rds"
  }

  variables {
    engine     = "mysql"
    use_aurora = true
  }

  assert {
    condition = (
      length(aws_db_instance.main) == 0 &&
      length(aws_rds_cluster.main) == 1 &&
      length(aws_rds_cluster_instance.writer) == 1 &&
      aws_rds_cluster.main[0].engine == "aurora-mysql" &&
      aws_rds_cluster.main[0].port == 3306
    )
    error_message = "Unexpected aurora_mysql configuration."
  }
}
run "rds_security" {
  command = plan

  module {
    source = "./modules/rds"
  }

  variables {
    engine                     = "postgres"
    use_aurora                 = false
    allowed_security_group_ids = ["sg-0123456789abcdef0"]
  }

  assert {
    condition = (
      aws_db_instance.main[0].publicly_accessible == false &&
      aws_db_instance.main[0].storage_encrypted == true &&
      aws_db_instance.main[0].manage_master_user_password == true &&
      aws_db_instance.main[0].deletion_protection == true &&
      aws_db_instance.main[0].backup_retention_period == 7
    )
    error_message = "RDS security settings are incorrect."
  }

  assert {
    condition = (
      length(aws_vpc_security_group_ingress_rule.database) == 1 &&
      aws_vpc_security_group_ingress_rule.database[0].from_port == 5432 &&
      aws_vpc_security_group_ingress_rule.database[0].to_port == 5432 &&
      aws_vpc_security_group_ingress_rule.database[0].referenced_security_group_id == "sg-0123456789abcdef0"
    )
    error_message = "Database ingress rules are incorrect."
  }
}

run "postgres_parameters" {
  command = plan

  module {
    source = "./modules/rds"
  }

  variables {
    engine          = "postgres"
    use_aurora      = false
    max_connections = 150

    postgres_parameters = {
      log_statement = "ddl"
      work_mem      = 8192
    }
  }

  assert {
    condition = (
      local.db_parameters.max_connections == "150" &&
      local.db_parameters.log_statement == "ddl" &&
      local.db_parameters.work_mem == "8192"
    )
    error_message = "PostgreSQL parameters are incorrect."
  }
}