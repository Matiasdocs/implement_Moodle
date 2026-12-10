# =============================================================================
# modules/networking/variables.tf — Entradas do módulo de rede
# =============================================================================

variable "project_name" {
  description = "Prefixo de nomenclatura para os recursos de rede."
  type        = string
}

variable "vpc_cidr" {
  description = "Bloco CIDR da VPC."
  type        = string
}

variable "public_subnet_cidrs" {
  description = "Lista de CIDRs das subnets públicas (2+ AZs)."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_cidrs) >= 2
    error_message = "São necessárias ao menos 2 subnets públicas em AZs distintas."
  }
}

variable "private_subnet_cidrs" {
  description = "Lista de CIDRs das subnets privadas (2+ AZs, exigidas pelo RDS)."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_cidrs) >= 2
    error_message = "São necessárias ao menos 2 subnets privadas em AZs distintas."
  }
}

variable "ssh_allowed_cidr" {
  description = "CIDR autorizado a acessar SSH (22). Use SEU_IP/32, nunca 0.0.0.0/0."
  type        = string
}

# TODO: (melhoria opcional) permitir uma lista de CIDRs de SSH (type list(string))
# para liberar acesso de mais de um IP (ex.: casa + faculdade).
