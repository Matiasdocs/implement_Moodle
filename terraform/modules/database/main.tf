# =============================================================================
# modules/database/main.tf — RDS PostgreSQL privado + DB Subnet Group
#
# O banco fica em subnets privadas (sem IP público), acessível apenas pelo
# Security Group da aplicação (sg-db permite 5432 só a partir do sg-app).
# As credenciais chegam por variáveis sensíveis — nunca em texto fixo no código.
# =============================================================================

# -----------------------------------------------------------------------------
# DB Subnet Group — exige subnets em pelo menos 2 Availability Zones
# -----------------------------------------------------------------------------
resource "aws_db_subnet_group" "main" {
  name       = "${var.project_name}-db-subnet-group"
  subnet_ids = var.private_subnet_ids

  tags = {
    Name = "${var.project_name}-db-subnet-group"
  }
}

# -----------------------------------------------------------------------------
# Instância RDS PostgreSQL
# -----------------------------------------------------------------------------
resource "aws_db_instance" "postgres" {
  identifier     = "${var.project_name}-rds"
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage = var.allocated_storage
  storage_type      = "gp2"
  storage_encrypted = var.storage_encrypted

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password
  port     = 5432

  db_subnet_group_name    = aws_db_subnet_group.main.name
  vpc_security_group_ids  = [var.db_security_group_id]
  publicly_accessible     = false
  multi_az                = var.multi_az
  backup_retention_period = var.backup_retention_period

  skip_final_snapshot = true
  deletion_protection = false
  apply_immediately   = true

  tags = {
    Name = "${var.project_name}-rds"
  }
}

# TODO: (melhoria opcional) em produção, habilitar multi_az=true, aumentar o
# backup_retention_period e gerenciar a senha via AWS Secrets Manager.
