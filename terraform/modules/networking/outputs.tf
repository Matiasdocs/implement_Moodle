# =============================================================================
# modules/networking/outputs.tf — Saídas consumidas pelos demais módulos
# =============================================================================

output "vpc_id" {
  description = "ID da VPC criada."
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs das subnets públicas (a EC2 usa a primeira)."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs das subnets privadas (usadas pelo DB Subnet Group)."
  value       = aws_subnet.private[*].id
}

output "app_security_group_id" {
  description = "ID do Security Group da aplicação (EC2)."
  value       = aws_security_group.app.id
}

output "db_security_group_id" {
  description = "ID do Security Group do banco (RDS)."
  value       = aws_security_group.db.id
}

# TODO: (melhoria opcional) exportar também os CIDRs/AZs das subnets para
# facilitar depuração e integração com outras stacks.
