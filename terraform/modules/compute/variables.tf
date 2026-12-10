# =============================================================================
# modules/compute/variables.tf — Entradas do módulo de computação (EC2)
# =============================================================================

variable "project_name" {
  description = "Prefixo de nomenclatura para os recursos de compute."
  type        = string
}

variable "public_subnet_id" {
  description = "ID da subnet pública onde a EC2 será criada."
  type        = string
}

variable "app_security_group_id" {
  description = "ID do Security Group da aplicação (sg-app) associado à EC2."
  type        = string
}

variable "iam_instance_profile_name" {
  description = "Nome do instance profile existente do Learner Lab (LabInstanceProfile)."
  type        = string
  default     = "LabInstanceProfile"
}

variable "instance_type" {
  description = "Tipo da instância EC2."
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Key pair para SSH (opcional; null = sem chave)."
  type        = string
  default     = null
}

variable "root_volume_size" {
  description = "Tamanho (GB) do volume raiz EBS gp3."
  type        = number
  default     = 30
}

# --- Parâmetros de conexão com o banco (injetados no user_data) -------------

variable "db_host" {
  description = "Host/endpoint do RDS PostgreSQL."
  type        = string
}

variable "db_port" {
  description = "Porta do RDS PostgreSQL."
  type        = number
  default     = 5432
}

variable "db_name" {
  description = "Nome do banco de dados do Moodle."
  type        = string
}

variable "db_user" {
  description = "Usuário do banco de dados."
  type        = string
}

variable "db_password" {
  description = "Senha do banco de dados (sensível)."
  type        = string
  sensitive   = true
}

# --- Parâmetros da aplicação Moodle -----------------------------------------

variable "moodle_admin_user" {
  description = "Usuário administrador inicial do Moodle."
  type        = string
  default     = "admin"
}

variable "moodle_admin_password" {
  description = "Senha do administrador do Moodle (sensível)."
  type        = string
  sensitive   = true
}

variable "moodle_site_name" {
  description = "Nome exibido no site Moodle."
  type        = string
  default     = "Moodle Challenge"
}

# TODO: (melhoria opcional) adicionar variável para a versão do Moodle e repassá-la
# ao user_data, permitindo fixar a tag da imagem em vez de usar a mais recente.
