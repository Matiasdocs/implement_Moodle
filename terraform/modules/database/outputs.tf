# =============================================================================
# modules/database/outputs.tf — Parâmetros de conexão expostos ao módulo compute
# =============================================================================

output "db_host" {
  description = "Hostname/endereço do RDS (sem a porta)."
  value       = aws_db_instance.postgres.address
}

output "db_port" {
  description = "Porta do RDS PostgreSQL."
  value       = aws_db_instance.postgres.port
}

output "db_endpoint" {
  description = "Endpoint completo do RDS (host:porta)."
  value       = aws_db_instance.postgres.endpoint
}

output "db_name" {
  description = "Nome do banco de dados."
  value       = aws_db_instance.postgres.db_name
}

output "db_username" {
  description = "Usuário do banco de dados."
  value       = aws_db_instance.postgres.username
  sensitive   = true
}

output "db_password" {
  description = "Senha do banco de dados."
  value       = var.db_password
  sensitive   = true
}

# TODO: (melhoria opcional) expor o ARN e o resource_id do RDS para auditoria
# (CloudTrail / Performance Insights).
