# Where RDS may place the instance: public subnets only.
resource "aws_db_subnet_group" "rds_public_access" {
  name       = "${var.db_identifier}-public"
  subnet_ids = var.public_subnet_ids
}

# Firewall: Postgres from your Mac only. Never 0.0.0.0/0.
resource "aws_security_group" "main_db" {
  name   = "${var.db_identifier}-db"
  vpc_id = var.vpc_id

  ingress {
    description = "Postgres from my Mac"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# A custom parameter group. The default group can't be edited, and Blue/Green needs
# logical replication switched on, which is a parameter.
resource "aws_db_parameter_group" "custom_parameter_group" {
  name   = "custom-pg${var.engine_version}"
  family = "postgres${var.engine_version}"

  # Blue/Green keeps green in sync through logical replication. Static: needs a reboot.
  parameter {
    name         = "rds.logical_replication"
    value        = "1"
    apply_method = "pending-reboot"
  }

  # Writes a log line whenever a session waits on a lock for longer than deadlock_timeout (1s).
  # Step 6 uses this to watch DROP INDEX block.
  parameter {
    name  = "log_lock_waits"
    value = "1"
  }

  # Logs every statement slower than 1 s, so REINDEX and bulk loads show up with timings.
  parameter {
    name  = "log_min_duration_statement"
    value = "1000"
  }
}

resource "aws_db_instance" "rds" {
  identifier     = var.db_identifier
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = "db.t4g.micro" # burstable: watch CPUCreditBalance during heavy steps

  allocated_storage = var.allocated_storage
  storage_type      = "gp3"

  db_subnet_group_name   = aws_db_subnet_group.rds_public_access.name
  vpc_security_group_ids = [aws_security_group.main_db.id]
  parameter_group_name   = aws_db_parameter_group.custom_parameter_group.name
  publicly_accessible    = true

  username                    = "postgres"
  manage_master_user_password = true # password lives in Secrets Manager (see step 10)

  backup_retention_period = 1     # automated backups on: keep it like prod
  skip_final_snapshot     = true  # a lab: no snapshot on destroy
  delete_automated_backups = true # the default: automated backups die with the instance.
  # Prod should say false (see step 11a). The data here
  # survives destroy through step 1g instead.
  deletion_protection     = false
  apply_immediately       = true
}