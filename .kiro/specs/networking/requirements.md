# Requirements — Módulo `networking`

## Introdução

Este documento especifica os requisitos do módulo Terraform `networking`, responsável
por toda a camada de rede da solução Moodle na AWS (Learner Lab, região `us-east-1`).
O módulo cria a VPC, as subnets públicas e privadas, o Internet Gateway, as route
tables e os dois security groups (`sg-app` e `sg-db`) que aplicam o princípio do
menor privilégio entre a aplicação (EC2) e o banco (RDS).

As restrições do AWS Academy Learner Lab moldam o módulo: não é permitido criar
recursos IAM, Route 53, ACM ou CloudFront.

## Requisitos

### Requisito 1 — VPC isolada

**User Story:** Como engenheiro de infraestrutura, quero uma VPC dedicada com DNS
habilitado, para que os recursos fiquem isolados e a EC2 receba um DNS público.

**Acceptance Criteria**
1. WHEN o módulo é aplicado THE SYSTEM SHALL criar uma `aws_vpc` com CIDR configurável (default `10.0.0.0/16`).
2. THE SYSTEM SHALL habilitar `enable_dns_support` e `enable_dns_hostnames`.
3. THE SYSTEM SHALL expor o `vpc_id` como output.

### Requisito 2 — Subnets em múltiplas AZs

**User Story:** Como engenheiro, quero subnets públicas e privadas em AZs distintas,
para hospedar a EC2 publicamente e o RDS de forma privada e com HA.

**Acceptance Criteria**
1. THE SYSTEM SHALL criar pelo menos 2 subnets públicas em AZs diferentes.
2. THE SYSTEM SHALL criar pelo menos 2 subnets privadas em AZs diferentes (exigidas pelo DB Subnet Group).
3. WHEN uma subnet é pública THE SYSTEM SHALL definir `map_public_ip_on_launch = true`.
4. IF a lista de CIDRs públicos ou privados tiver menos de 2 entradas THEN THE SYSTEM SHALL falhar na validação de variáveis.
5. THE SYSTEM SHALL expor `public_subnet_ids` e `private_subnet_ids` como outputs.

### Requisito 3 — Conectividade com a internet

**User Story:** Como usuário, quero acessar o Moodle pela internet, para usar a
plataforma pelo DNS público da EC2.

**Acceptance Criteria**
1. THE SYSTEM SHALL criar um `aws_internet_gateway` associado à VPC.
2. THE SYSTEM SHALL criar uma route table pública com rota `0.0.0.0/0 → IGW`.
3. THE SYSTEM SHALL associar todas as subnets públicas à route table pública.
4. THE SYSTEM SHALL NOT criar rota de saída para a internet nas subnets privadas.

### Requisito 4 — Segurança por Security Groups (menor privilégio)

**User Story:** Como responsável pela segurança, quero que o banco só aceite conexões
da aplicação, para que o RDS nunca fique exposto.

**Acceptance Criteria**
1. THE SYSTEM SHALL criar `sg-app` permitindo ingress TCP 80 de `0.0.0.0/0`.
2. THE SYSTEM SHALL permitir ingress TCP 22 em `sg-app` apenas a partir de `ssh_allowed_cidr`.
3. THE SYSTEM SHALL criar `sg-db` permitindo ingress TCP 5432 **apenas** a partir de `sg-app` (via `security_groups`, não CIDR).
4. THE SYSTEM SHALL NOT permitir origem `0.0.0.0/0` na porta 5432.
5. THE SYSTEM SHALL expor `app_security_group_id` e `db_security_group_id` como outputs.

### Requisito 5 — Conformidade com o Learner Lab

**User Story:** Como aluno, quero que o módulo respeite as restrições do Learner Lab,
para que o `terraform apply` não falhe com `AccessDenied`.

**Acceptance Criteria**
1. THE SYSTEM SHALL NOT declarar recursos `aws_iam_*`, `aws_route53_*`, `aws_acm_*` ou `aws_cloudfront_*`.
2. THE SYSTEM SHALL operar integralmente na região `us-east-1`.
