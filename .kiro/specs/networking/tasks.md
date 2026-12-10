# Implementation Plan — Módulo `networking`

- [x] 1. Declarar variáveis de entrada com validação
  - Criar `variables.tf` com `project_name`, `vpc_cidr`, `public_subnet_cidrs`,
    `private_subnet_cidrs` e `ssh_allowed_cidr`.
  - Adicionar `validation` exigindo ≥ 2 CIDRs públicos e ≥ 2 privados.
  - _Requisitos: 1.1, 2.1, 2.2, 2.4, 4.2_

- [x] 2. Criar a VPC e descobrir as AZs
  - Declarar `aws_vpc.main` com DNS habilitado.
  - Adicionar `data "aws_availability_zones" "available"`.
  - _Requisitos: 1.1, 1.2, 2.1, 2.2_

- [x] 3. Provisionar subnets públicas e privadas via `count`
  - Criar `aws_subnet.public` (com `map_public_ip_on_launch`) e `aws_subnet.private`.
  - Distribuir pelas AZs usando `count.index`.
  - _Requisitos: 2.1, 2.2, 2.3_

- [x] 4. Configurar Internet Gateway e route table pública
  - Criar `aws_internet_gateway`, `aws_route_table` (0.0.0.0/0 → IGW) e associações.
  - _Requisitos: 3.1, 3.2, 3.3, 3.4_

- [x] 5. Implementar os Security Groups com menor privilégio
  - `sg-app`: ingress 80 (público) e 22 (ssh_allowed_cidr); egress all.
  - `sg-db`: ingress 5432 apenas de `sg-app`; egress all.
  - _Requisitos: 4.1, 4.2, 4.3, 4.4_

- [x] 6. Expor os outputs do módulo
  - `vpc_id`, `public_subnet_ids`, `private_subnet_ids`,
    `app_security_group_id`, `db_security_group_id`.
  - _Requisitos: 1.3, 2.5, 4.5_

- [x] 7. Validar formatação e sintaxe
  - Rodar `terraform fmt -check -recursive` e `terraform validate`.
  - Garantir conformidade com o Learner Lab (sem recursos IAM/Route53/ACM/CloudFront).
  - _Requisitos: 5.1, 5.2_

- [ ] 8. (Opcional/futuro) Suportar lista de CIDRs de SSH
  - Alterar `ssh_allowed_cidr` para `list(string)` e iterar as regras de ingress.
  - _Requisitos: 4.2_

- [ ] 9. (Opcional/futuro) Adicionar NAT Gateway para as subnets privadas
  - Necessário apenas se o RDS precisar de saída para a internet (ex.: extensões).
  - _Requisitos: 3.4_
