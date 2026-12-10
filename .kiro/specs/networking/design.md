# Design — Módulo `networking`

## Overview

O módulo `networking` encapsula a camada de rede da solução. Ele é consumido pela
raiz (`terraform/main.tf`) e expõe, por outputs, os identificadores que os módulos
`compute` e `database` precisam (subnets e security groups). O design prioriza
isolamento (RDS sem acesso externo) e menor privilégio (banco acessível só pela
aplicação).

## Architecture

```text
VPC 10.0.0.0/16
├── Internet Gateway ──► Route Table pública (0.0.0.0/0 → IGW)
│        └── associada a todas as subnets públicas
├── Subnets públicas  [10.0.1.0/24 (az a), 10.0.2.0/24 (az b)]  → EC2
├── Subnets privadas  [10.0.11.0/24 (az a), 10.0.12.0/24 (az b)] → RDS (subnet group)
├── sg-app: ingress 80 (0.0.0.0/0), 22 (ssh_allowed_cidr); egress all
└── sg-db : ingress 5432 (source = sg-app); egress all
```

## Decisões de Design

| Decisão | Escolha | Justificativa |
|---|---|---|
| Distribuição por AZ | `data "aws_availability_zones"` + `count` | Evita hardcode de AZ; distribui subnets automaticamente e torna o módulo portável entre regiões. |
| Criação de subnets | `count` sobre `list(string)` de CIDRs | Permite 2+ subnets por tier com código enxuto (DRY) e `validation` para exigir o mínimo de 2. |
| Referência entre SGs | `security_groups = [sg-app]` no `sg-db` | Menor privilégio real: o acesso ao banco acompanha a identidade do SG, não um IP/CIDR que pode mudar. |
| SSH restrito | `var.ssh_allowed_cidr` sem default | Força o aluno a informar o próprio IP/32, evitando `0.0.0.0/0` por descuido. |
| Subnets privadas sem NAT | Sem NAT Gateway | O RDS não precisa de saída para a internet; evita custo de NAT no Learner Lab. |

## Components and Interfaces

**Inputs**
- `project_name` (string) — prefixo de nomes/tags.
- `vpc_cidr` (string) — CIDR da VPC.
- `public_subnet_cidrs` / `private_subnet_cidrs` (list(string)) — 2+ cada.
- `ssh_allowed_cidr` (string) — CIDR autorizado no SSH.

**Outputs**
- `vpc_id`, `public_subnet_ids`, `private_subnet_ids`, `app_security_group_id`, `db_security_group_id`.

**Recursos**
- `aws_vpc`, `aws_subnet` (public/private via count), `aws_internet_gateway`,
  `aws_route_table` + `aws_route_table_association`, `aws_security_group` (app/db),
  `data.aws_availability_zones`.

## Error Handling

- `validation` nos CIDRs garante ≥ 2 subnets por tier (falha cedo, com mensagem clara).
- Nenhum recurso IAM/Route53/ACM/CloudFront é criado — evita `AccessDenied` no Learner Lab.

## Testing Strategy

- `terraform fmt -check -recursive` e `terraform validate` no CI (`terraform-validate.yml`).
- `terraform plan` no PR (`terraform-plan.yml`).
- Testes de estrutura do repositório em `tests/` (`pytest -v`), incluindo a presença
  dos arquivos `main.tf`, `variables.tf` e `outputs.tf` do módulo.
