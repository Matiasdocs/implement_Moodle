# =============================================================================
# modules/database/variables.tf — Entradas do módulo de banco de dados (RDS)
# =============================================================================

variable "project_name" {
  description = "Prefixo de nomenclatura para os recursos de banco de dados."
  type        = string
}

variable "private_subnet_ids" {
  description = "IDs das subnets privadas (2+ AZs) para o DB Subnet Group."
  type        = list(string)
}

variable "db_security_group_id" {
  description = "ID do Security Group do RDS (sg-db)."
  type        = string
}

variable "engine_version" {
  description = "Versão do engine PostgreSQL."
  type        = string
  default     = "15"
}

variable "instance_class" {
  description = "Classe da instância RDS."
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Armazenamento alocado (GB)."
  type        = number
  default     = 20
}

variable "db_name" {
  description = "Nome do banco de dados do Moodle."
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário administrador do banco."
  type        = string
  default     = "moodleadmin"
}

variable "db_password" {
  description = "Senha do banco de dados (obrigatória, sensível)."
  type        = string
  sensitive   = true
}

variable "multi_az" {
  description = "Habilita Multi-AZ (produção). No Learner Lab, manter false para custo."
  type        = bool
  default     = false
}

variable "storage_encrypted" {
  description = "Criptografia em repouso do armazenamento do RDS."
  type        = bool
  default     = true
}

variable "backup_retention_period" {
  description = "Dias de retenção de backups automáticos."
  type        = number
  default     = 7
}

# TODO: (melhoria opcional) adicionar variável para janela de manutenção e de
# backup (maintenance_window / backup_window) alinhadas ao fuso do projeto.
