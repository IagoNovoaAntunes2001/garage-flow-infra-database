resource "aws_security_group" "database" {
  count       = var.enable_database ? 1 : 0
  name        = "${var.project}-shared-database"
  description = "Private PostgreSQL, EKS and customer-auth only"
  vpc_id      = var.vpc_id
}

resource "aws_vpc_security_group_ingress_rule" "database_from_nodes" {
  count                        = var.enable_database ? 1 : 0
  security_group_id            = aws_security_group.database[0].id
  referenced_security_group_id = var.node_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

# The Lambda state owns its own ingress rule into this SG after bootstrap.
resource "aws_db_subnet_group" "database" {
  count      = var.enable_database ? 1 : 0
  name       = "${var.project}-shared-database"
  subnet_ids = var.private_subnet_ids
}

resource "aws_db_parameter_group" "database" {
  count  = var.enable_database ? 1 : 0
  name   = "${var.project}-shared-postgres16-tls"
  family = "postgres16"
  parameter {
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "pending-reboot"
  }
}

resource "aws_db_instance" "database" {
  count                       = var.enable_database ? 1 : 0
  identifier                  = "${var.project}-shared-postgres"
  engine                      = "postgres"
  engine_version              = var.postgres_version
  instance_class              = var.db_instance_class
  allocated_storage           = 20
  storage_type                = "gp3"
  storage_encrypted           = true
  db_name                     = "garageflow"
  username                    = "garage_admin"
  manage_master_user_password = true
  db_subnet_group_name        = aws_db_subnet_group.database[0].name
  parameter_group_name        = aws_db_parameter_group.database[0].name
  vpc_security_group_ids      = [aws_security_group.database[0].id]
  publicly_accessible         = false
  multi_az                    = var.db_multi_az
  backup_retention_period     = var.db_backup_retention_days
  deletion_protection         = true
  skip_final_snapshot         = false
  final_snapshot_identifier   = var.final_snapshot_identifier

  lifecycle {
    prevent_destroy = true
  }
}

# Only secret containers are managed in Terraform; values and SQL grants must
# be bootstrapped outside state after database creation and verified separately.
resource "aws_secretsmanager_secret" "application" {
  for_each = var.enable_database ? toset(["homologacao", "producao"]) : toset([])
  name     = "${var.project}/${each.key}/database-app"
  tags     = { env = each.key }
}

resource "aws_secretsmanager_secret" "customer_readonly" {
  for_each = var.enable_database ? toset(["homologacao", "producao"]) : toset([])
  name     = "${var.project}/${each.key}/database-readonly"
  tags     = { env = each.key }
}
