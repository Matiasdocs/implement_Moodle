# Design de Arquitetura — Moodle na AWS (Learner Lab)

> Documento gerado a partir de `docs/architecture-design-template.md` como entregável
> **obrigatório** da Prova do Segundo Bimestre. Descreve a solução realmente
> implementada em `terraform/` (módulos `networking`, `compute` e `database`).

---

## Visão Geral

Esta solução provisiona, via Terraform, toda a infraestrutura necessária para executar o **Moodle 4.1** na nuvem AWS, dentro das restrições do **AWS Academy Learner Lab** (região `us-east-1`, sem criação de recursos IAM, sem Route 53/ACM/CloudFront). O objetivo é reproduzir, em nuvem, o mesmo ambiente validado localmente com Docker, agora com um banco de dados gerenciado e isolado em rede privada.

A infraestrutura é composta por três módulos Terraform independentes e compostos pela raiz do projeto: `networking` (VPC, subnets, Internet Gateway, route tables e security groups), `compute` (instância EC2 que roda o Moodle em Docker) e `database` (RDS PostgreSQL gerenciado em subnets privadas). A raiz (`terraform/main.tf`) orquestra a ordem de criação por meio das referências entre módulos — `networking` → `database` → `compute` — garantindo que o endpoint do RDS já exista quando a EC2 for inicializada.

O Moodle roda como contêiner na EC2: um script `user_data.sh` é injetado via `templatefile()` e, no boot, instala o Docker Engine e o Docker Compose v2, gera os arquivos `.env` e `docker-compose.yml` com os parâmetros de conexão do RDS e executa `docker compose up -d`. O acesso do usuário final se dá por HTTP (porta 80) através do **DNS público da EC2** — o Learner Lab não permite ACM/CloudFront, então não há TLS nativo, conforme previsto no desafio.

As decisões de alto nível foram guiadas por três princípios: (1) **segurança por isolamento** — o banco nunca é exposto à internet; (2) **menor privilégio** — o RDS só aceita conexões vindas do security group da aplicação; e (3) **custo mínimo** — tipos de instância elegíveis ao crédito do Learner Lab (`t3.micro` e `db.t3.micro`).

## Diagrama de Arquitetura

O diagrama abaixo cobre VPC, subnets públicas e privadas, EC2, RDS, Security Groups e o fluxo `Internet → IGW → EC2 → RDS`.

```text
                                Internet
                                   │  HTTP :80  (usuário → DNS público da EC2)
                                   ▼
                        ┌────────────────────┐
                        │  Internet Gateway  │
                        └─────────┬──────────┘
                                  │
   VPC  10.0.0.0/16  (us-east-1) │   Route Table pública: 0.0.0.0/0 → IGW
   ┌──────────────────────────────┼───────────────────────────────────────────┐
   │                              │                                             │
   │  ┌───────────────────────────▼──────────────┐    SECURITY GROUP sg-app    │
   │  │ Subnet PÚBLICA 10.0.1.0/24  (AZ us-east-1a)│    ingress 80  ← 0.0.0.0/0 │
   │  │  ┌─────────────────────────────────────┐  │    ingress 22  ← SEU_IP/32 │
   │  │  │ EC2 t3.micro — Amazon Linux 2023     │  │    egress  all             │
   │  │  │ Docker + Moodle 4.1 (bitnami) :80    │  │    IAM: LabInstanceProfile │
   │  │  └───────────────────┬─────────────────┘  │                            │
   │  └──────────────────────┼────────────────────┘                            │
   │  ┌──────────────────────┼────────────────────┐                            │
   │  │ Subnet PÚBLICA 10.0.2.0/24 (AZ us-east-1b) │  (alta disponibilidade/HA) │
   │  └──────────────────────┼────────────────────┘                            │
   │                         │ PostgreSQL :5432   (somente sg-app → sg-db)      │
   │                         ▼                                                  │
   │  ┌──────────────────────────────────────────┐    SECURITY GROUP sg-db     │
   │  │ DB SUBNET GROUP (2 AZs, subnets privadas) │    ingress 5432 ← sg-app    │
   │  │  • 10.0.11.0/24  (AZ us-east-1a)          │    egress  all              │
   │  │  • 10.0.12.0/24  (AZ us-east-1b)          │                             │
   │  │  ┌────────────────────────────────────┐  │                             │
   │  │  │ RDS PostgreSQL 15 — db.t3.micro     │  │                             │
   │  │  │ publicly_accessible = false         │  │                             │
   │  │  │ storage_encrypted   = true          │  │                             │
   │  │  └────────────────────────────────────┘  │                             │
   │  └──────────────────────────────────────────┘                             │
   └────────────────────────────────────────────────────────────────────────── ┘

   Fluxo de dados:
   Navegador ──HTTP:80──▶ IGW ──▶ EC2 (Moodle/Docker) ──PostgreSQL:5432──▶ RDS (privado)
```

![Diagrama de referência](img/diagrama.png)

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.micro` | Tipo exigido na especificação da prova (módulo `compute`) e elegível ao crédito do Learner Lab; suficiente para uma instância de estudo do Moodle. Parametrizado em `var.instance_type`, permitindo subir para `t3.small/medium` em produção sem alterar o módulo. |
| Engine do banco de dados | RDS PostgreSQL 15 | Mesma engine e versão (`postgres:15`) do ambiente Docker local, garantindo paridade dev/prod; totalmente suportada pelo RDS no Learner Lab. |
| Classe da instância RDS | `db.t3.micro` | Menor classe disponível no RDS — custo mínimo e carga adequada ao escopo educacional. |
| AMI da EC2 | Amazon Linux 2023 (via `data "aws_ami"`) | AMI mantida pela AWS, com Docker disponível via `dnf`; o `data source` com `most_recent = true` garante sempre a imagem mais recente e evita hardcode de ID de AMI (que varia por região). |
| Topologia de rede | 2 subnets públicas + 2 privadas (2 AZs) | A EC2 fica em subnet pública (acesso HTTP/SSH); o RDS fica em subnets privadas por segurança. Duas AZs são obrigatórias para o `aws_db_subnet_group` e preparam o terreno para HA. |
| Deploy do Moodle | `templatefile()` + `docker compose` no `user_data` | Torna o boot 100% reproduzível (imutável): a instância sobe o Moodle sozinha, sem passos manuais, consumindo os parâmetros do RDS gerados pelo Terraform. |
| Acesso IAM na EC2 | `LabInstanceProfile` (string) | O Learner Lab proíbe criar roles/instance profiles IAM; referenciamos o profile pré-existente por nome, sem nenhum bloco `resource "aws_iam_*"`. |
| Sem HTTPS | HTTP :80 via DNS público da EC2 | ACM e CloudFront são bloqueados no Learner Lab; o DNS público da EC2 é a alternativa aceita pelo desafio. |
| Gestão de segredos | `variables` com `sensitive = true`, sem default | Senhas (`db_password`, `moodle_admin_password`) vêm de `terraform.tfvars` (git-ignorado) ou `TF_VAR_*`; nunca ficam em texto fixo no código nem no estado versionado. |

## Componentes

### VPC

`aws_vpc.main` — bloco CIDR `10.0.0.0/16`, com `enable_dns_support = true` e `enable_dns_hostnames = true` (necessário para a EC2 receber um DNS público resolvível). Toda a solução vive dentro desta VPC, isolada logicamente de outras redes.

### Subnets

Criadas com `count` a partir de listas de CIDR, distribuídas automaticamente pelas AZs retornadas por `data "aws_availability_zones"`:

| Subnet | Tipo | CIDR | AZ | Hospeda |
|---|---|---|---|---|
| `public[0]` | Pública | `10.0.1.0/24` | us-east-1a | Instância EC2 (Moodle) |
| `public[1]` | Pública | `10.0.2.0/24` | us-east-1b | Reserva/HA (expansão futura) |
| `private[0]` | Privada | `10.0.11.0/24` | us-east-1a | RDS (DB Subnet Group) |
| `private[1]` | Privada | `10.0.12.0/24` | us-east-1b | RDS (DB Subnet Group) |

As subnets públicas têm `map_public_ip_on_launch = true`; as privadas não têm rota para a internet.

### Internet Gateway e Route Table

`aws_internet_gateway.main` conecta a VPC à internet. A `aws_route_table.public` tem a rota `0.0.0.0/0 → IGW` e é associada a **todas** as subnets públicas via `aws_route_table_association`. As subnets privadas permanecem sem rota de saída para a internet (isolamento do RDS).

### Security Group — EC2 (`sg-app`)

`aws_security_group.app`. Ingresso: TCP **80** de `0.0.0.0/0` (acesso público ao Moodle) e TCP **22** apenas de `var.ssh_allowed_cidr` (seu IP/32). Egresso: liberado (a EC2 precisa baixar imagens Docker e pacotes).

### Security Group — RDS (`sg-db`)

`aws_security_group.db`. Ingresso: TCP **5432** com origem **`security_groups = [sg-app]`** — ou seja, somente a EC2 pode falar com o banco; nenhum CIDR externo é permitido. Egresso: liberado. Esta é a aplicação direta do princípio do menor privilégio.

### Instância EC2

`aws_instance.moodle` — `t3.micro`, AMI Amazon Linux 2023, na subnet pública `public[0]`, com `associate_public_ip_address = true`, `vpc_security_group_ids = [sg-app]` e `iam_instance_profile = "LabInstanceProfile"`. O `user_data` é renderizado por `templatefile("user_data.sh", {...})` e, no boot, instala Docker + Compose e sobe o Moodle conectado ao RDS. Volume raiz: 30 GB `gp3` criptografado.

### RDS PostgreSQL

`aws_db_instance.postgres` — engine `postgres` 15, classe `db.t3.micro`, 20 GB `gp2`, `storage_encrypted = true`, `publicly_accessible = false`, `multi_az = false` (custo), em `aws_db_subnet_group.main` (2 AZs privadas), protegido pelo `sg-db`. Usuário, senha e nome do banco vêm de variáveis sensíveis; `skip_final_snapshot = true` para facilitar o `destroy` no Lab.

## Segurança

- **Isolamento de rede:** o RDS está em subnets privadas, com `publicly_accessible = false` e sem rota para o IGW — é inatingível a partir da internet.
- **Menor privilégio nos Security Groups:** `sg-db` aceita a porta 5432 **apenas** do `sg-app` (referência por security group, não por CIDR). O `sg-app` expõe só 80 (público) e 22 (restrito ao IP do aluno, nunca `0.0.0.0/0`).
- **Gestão de credenciais:** `db_password` e `moodle_admin_password` são `sensitive = true`, sem valor padrão; são fornecidas por `terraform.tfvars` (bloqueado no `.gitignore` por `*.tfvars`) ou por `TF_VAR_*`. Nenhuma senha aparece em texto fixo no código.
- **Estado do Terraform:** `terraform.tfstate` (que contém valores sensíveis) está no `.gitignore` e nunca é versionado.
- **IAM sem escalonamento:** nenhum recurso IAM é criado; usa-se o `LabInstanceProfile` existente, respeitando as restrições do Learner Lab.
- **Criptografia em repouso:** volume EBS da EC2 e armazenamento do RDS com `encrypted/storage_encrypted = true`.
- **Credenciais da AWS no CI:** o workflow usa secrets do GitHub (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`), nunca credenciais em arquivos.

## Escalabilidade

**Limitações atuais (Learner Lab):** instância única `t3.micro`, RDS `db.t3.micro` single-AZ, sem Auto Scaling e sem Load Balancer. É um ambiente de estudo, não de produção; o foco é correção e segurança, não alta carga.

**Como escalar em produção (evolução natural da mesma base Terraform):**

- **Camada web elástica:** transformar a EC2 em um *Launch Template* + *Auto Scaling Group* atrás de um *Application Load Balancer*, distribuindo o Moodle por múltiplas AZs (as 2 subnets públicas já existem).
- **Banco resiliente:** `multi_az = true` no RDS (failover automático) e *read replicas* para leitura; a variável `multi_az` já está parametrizada no módulo `database`.
- **Estado compartilhado do Moodle:** mover `moodledata` para Amazon EFS, permitindo múltiplas instâncias lendo/gravando o mesmo volume.
- **TLS e borda:** ACM + ALB (HTTPS) e CloudFront como CDN — disponíveis fora do Learner Lab.
- **Estado do Terraform remoto:** backend S3 + DynamoDB (lock) para trabalho em equipe.
- **Mudanças no Terraform:** acrescentar um módulo `autoscaling` (ASG + ALB + target group), ativar `multi_az`, adicionar um módulo `efs` e um `backend.tf` com S3 — sem reescrever os módulos atuais.

## Custo Estimado

Estimativa para `us-east-1`, On-Demand, uso contínuo (730 h/mês). No Learner Lab o custo real é coberto pelo crédito educacional; os valores abaixo representam o equivalente On-Demand.

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.micro`, On-Demand, 730 h | ~ US$ 7,60 |
| RDS PostgreSQL | `db.t3.micro`, single-AZ, 730 h | ~ US$ 13,10 |
| Armazenamento RDS | 20 GB gp2 | ~ US$ 2,30 |
| Armazenamento EBS (EC2) | 30 GB gp3 | ~ US$ 2,40 |
| Transferência de dados | ~ 10 GB saída/mês | ~ US$ 0,90 |
| **Total estimado** | | **~ US$ 26,30/mês** |

> Valores aproximados com base na tabela pública da AWS (us-east-1). Gere uma estimativa específica e um link compartilhável na [AWS Pricing Calculator](https://calculator.aws/). Para zerar custos após o uso, rode `terraform destroy` e encerre o Lab ("End Lab").
