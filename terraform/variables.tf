# =============================================================================
# variables.tf (raiz) — Variáveis de entrada da infraestrutura
#
# Credenciais sensíveis (db_password, moodle_admin_password) NÃO têm valor
# padrão: são obrigatórias e devem vir de terraform.tfvars (não versionado) ou
# de variáveis de ambiente TF_VAR_*. Veja terraform.tfvars.example.
# =============================================================================

variable "region" {
  description = "Região AWS (restrição do Learner Lab: usar us-east-1)."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefixo de nomenclatura aplicado às tags e nomes dos recursos."
  type        = string
  default     = "moodle-challenge"
}

# -----------------------------------------------------------------------------
# Rede (módulo networking)
# -----------------------------------------------------------------------------

variable "vpc_cidr" {
  description = "Bloco CIDR da VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDRs das subnets públicas (2+ AZs). A EC2 fica na primeira."
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDRs das subnets privadas (2+ AZs, exigidas pelo DB Subnet Group)."
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "ssh_allowed_cidr" {
  description = "CIDR autorizado a acessar a EC2 via SSH (22). Use SEU_IP/32, nunca 0.0.0.0/0."
  type        = string
  # TODO: defina seu IP em terraform.tfvars, ex.: ssh_allowed_cidr = "203.0.113.10/32"
}

# -----------------------------------------------------------------------------
# Compute (módulo compute)
# -----------------------------------------------------------------------------

variable "instance_type" {
  description = "Tipo da instância EC2 (prova: t3.micro)."
  type        = string
  default     = "t3.micro"
}

variable "iam_instance_profile_name" {
  description = "Instance profile existente do Learner Lab (não criar roles IAM)."
  type        = string
  default     = "LabInstanceProfile"
}

variable "key_name" {
  description = "Nome de um key pair existente para SSH (opcional; null = sem chave)."
  type        = string
  default     = null
}

variable "root_volume_size" {
  description = "Tamanho (GB) do volume raiz EBS gp3 da EC2."
  type        = number
  default     = 30
}

# -----------------------------------------------------------------------------
# Banco de dados (módulo database)
# -----------------------------------------------------------------------------

variable "db_engine_version" {
  description = "Versão do engine PostgreSQL no RDS."
  type        = string
  default     = "15"
}

variable "db_instance_class" {
  description = "Classe da instância RDS (prova: db.t3.micro)."
  type        = string
  default     = "db.t3.micro"
}

variable "db_allocated_storage" {
  description = "Armazenamento alocado (GB) do RDS."
  type        = number
  default     = 20
}

variable "db_name" {
  description = "Nome do banco de dados do Moodle."
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário administrador do banco de dados."
  type        = string
  default     = "moodleadmin"
}

variable "db_password" {
  description = "Senha do banco de dados (obrigatória, sem default; via tfvars/TF_VAR_)."
  type        = string
  sensitive   = true
}

# -----------------------------------------------------------------------------
# Aplicação Moodle (injetada na EC2 via user_data)
# -----------------------------------------------------------------------------

variable "moodle_admin_user" {
  description = "Usuário administrador inicial do Moodle."
  type        = string
  default     = "admin"
}

variable "moodle_admin_password" {
  description = "Senha do administrador do Moodle (obrigatória, sem default)."
  type        = string
  sensitive   = true
}

variable "moodle_site_name" {
  description = "Nome exibido no site Moodle."
  type        = string
  default     = "Moodle Challenge"
}
