# =============================================================================
# modules/compute/outputs.tf — Saídas do módulo de computação
# =============================================================================

output "instance_id" {
  description = "ID da instância EC2."
  value       = aws_instance.moodle.id
}

output "public_ip" {
  description = "IP público da instância EC2."
  value       = aws_instance.moodle.public_ip
}

output "public_dns" {
  description = "DNS público da instância EC2 (usado para acessar o Moodle)."
  value       = aws_instance.moodle.public_dns
}

# TODO: (melhoria opcional) expor o ARN da instância para uso em políticas/alarmes.
