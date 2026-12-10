# =============================================================================
# outputs.tf (raiz) — Saídas úteis após o apply
# =============================================================================

output "moodle_url" {
  description = "URL pública de acesso ao Moodle (HTTP na porta 80, via DNS da EC2)."
  value       = "http://${module.compute.public_dns}"
}

output "ec2_public_ip" {
  description = "IP público da instância EC2."
  value       = module.compute.public_ip
}

output "ec2_public_dns" {
  description = "DNS público da instância EC2."
  value       = module.compute.public_dns
}

output "rds_endpoint" {
  description = "Endpoint (host:porta) do RDS PostgreSQL."
  value       = module.database.db_endpoint
  sensitive   = true
}

# TODO: (melhoria opcional) exportar o ID da VPC e das subnets caso você integre
# esta stack com outros projetos Terraform via remote state / data sources.
