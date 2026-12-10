# =============================================================================
# versions.tf — Versões do Terraform e dos providers + configuração do provider
#
# Este é o único arquivo .tf pré-definido como "funcional" na raiz do projeto.
# Ele fixa a versão do Terraform (>= 1.5) e do provider AWS (~> 5.0), conforme
# exigido pelo desafio, e configura a região us-east-1 (restrição do Learner Lab).
# =============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project_name
      ManagedBy = "Terraform"
    }
  }
}
