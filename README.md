# Moodle Docker AWS Challenge

Este repositório é um **template educacional** para um desafio que combina containerização com Docker, infraestrutura como código com Terraform e deploy na nuvem AWS usando o ambiente AWS Learn Lab. O template entrega um ambiente Docker local de referência rodando Moodle 4.x com PostgreSQL 15, além do scaffolding de arquivos, documentação, pipelines de CI/CD e scripts de validação. Os módulos Terraform funcionais e o desenho técnico de arquitetura são **entregas obrigatórias do aluno**.

→ **[Leia o desafio completo](CHALLENGE.md)**


## Pré-requisitos

Antes de começar, verifique se você tem as seguintes ferramentas instaladas e configuradas:

| Ferramenta | Versão mínima | Observação |
|---|---|---|
| [Docker Engine](https://docs.docker.com/get-docker/) | 24.x | Inclui o Docker Compose v2 (`docker compose`) |
| [Terraform](https://developer.hashicorp.com/terraform/install) | 1.5+ | Provider AWS `~> 5.0` |
| [AWS CLI](https://aws.amazon.com/cli/) | 2.x | Para configurar as credenciais do Learn Lab |
| [Git](https://git-scm.com/) | 2.x | Para clonar/forkar o template |
| [Python](https://www.python.org/) | 3.8+ | Para rodar os testes (`pytest` + `hypothesis`) |
| Conta AWS Learn Lab | — | Credenciais temporárias obtidas no portal AWS Academy |

> O ambiente **AWS Learn Lab** fornece credenciais temporárias com permissões restritas (sem IAM, Route 53, ACM ou CloudFront). Consulte [`docs/aws-learn-lab-setup.md`](docs/aws-learn-lab-setup.md) para configurá-las.



## Estrutura do Repositório

```
.
├── .github/
│   └── workflows/                       # Pipelines de CI/CD (GitHub Actions)
│       ├── docker-lint.yml              #   - Lint do Dockerfile (hadolint)
│       ├── health-check.yml             #   - Health check manual (workflow_dispatch)
│       ├── terraform-plan.yml           #   - Stub: terraform plan (a implementar)
│       └── terraform-validate.yml       #   - fmt-check + validate
├── docker/                              # Ambiente Docker local de referência (funcional)
│   ├── .env.example                     #   - Variáveis de ambiente documentadas
│   ├── Dockerfile                       #   - Imagem Moodle customizada (extensões PHP)
│   └── docker-compose.yml               #   - Orquestra Moodle + PostgreSQL 15
├── docs/                                # Documentação do desafio
│   ├── architecture-design-template.md  #   - Template do desenho técnico (entrega do aluno)
│   ├── architecture.md                  #   - Arquitetura de referência (gabarito)
│   ├── aws-learn-lab-setup.md           #   - Credenciais e limitações do Learn Lab
│   ├── evaluation-rubric.md             #   - Rubrica de avaliação
│   ├── img/                             #   - Imagens usadas na documentação
│   ├── security-practices.md            #   - Boas práticas de segurança
│   ├── terraform-guide.md               #   - Guia dos comandos Terraform
│   └── troubleshooting.md              #   - Problemas comuns e soluções
├── scripts/
│   └── health-check.sh                  # Verificação automatizada do Moodle
├── tests/                               # Testes de propriedade (pytest + Hypothesis)
│   ├── conftest.py                      #   - Fixtures compartilhadas (repo_root)
│   ├── test_architecture_template_sections.py
│   ├── test_compose_no_hardcoded_creds.py
│   ├── test_dockerfile_extensions.py
│   ├── test_docs_exist.py
│   ├── test_gitignore_patterns.py
│   ├── test_health_check.py
│   ├── test_terraform_module_structure.py
│   ├── test_todo_comments.py
│   └── test_workflow_step_comments.py
├── .gitignore                           # Padrões de segurança (secrets, estado, etc.)
├── CHALLENGE.md                         # Objetivos, entregas e critérios do desafio
├── LICENSE                              # Licença do projeto
├── pyproject.toml                       # Configuração do projeto e dependências de teste
└── README.md                            # Este arquivo (ponto de entrada)
```

> **Nota:** o diretório `terraform/` foi **implementado nesta entrega** (módulos `networking`, `compute` e `database`, além de `versions.tf`, `main.tf`, `variables.tf`, `outputs.tf` e `terraform.tfvars.example`). Veja a seção [Infraestrutura AWS com Terraform](#infraestrutura-aws-com-terraform).



## Ambiente Docker Local

O template entrega um stack Docker funcional para você validar o Moodle localmente antes do deploy na AWS.

```bash
# 1. Entre no diretório docker/
cd docker

# 2. Copie o arquivo de exemplo e preencha as senhas
cp .env.example .env
#    Edite .env e substitua os valores de exemplo (POSTGRES_PASSWORD, MOODLE_PASSWORD, etc.)

# 3. Suba os contêineres (Moodle + PostgreSQL)
docker compose up -d

# 4. Acesse o Moodle no navegador
#    → http://localhost:8080
```

Comandos úteis para gerenciar o ambiente:

```bash
docker compose ps              # Verifica o status dos contêineres
docker compose logs -f moodle  # Acompanha os logs do Moodle
docker compose down            # Para e remove os contêineres
docker compose down -v         # Para e remove os contêineres E os volumes (apaga os dados)
```

O `docker-compose.yml` mapeia a porta `8080` do host para a porta `80` do contêiner Moodle e garante que o Moodle só inicia após o PostgreSQL estar saudável (`depends_on: condition: service_healthy`). Os dados são persistidos em volumes nomeados (`db_data`, `moodle_data`, `moodle_www`).

### Health Check

Após subir o ambiente (local ou na AWS), valide se o Moodle está respondendo corretamente:

```bash
./scripts/health-check.sh http://localhost:8080
# Para a instância EC2 na AWS, use o DNS público:
# ./scripts/health-check.sh http://ec2-XX-XX-XX-XX.compute-1.amazonaws.com
```

O script realiza **3 verificações** em sequência, com até 3 tentativas (intervalo de 30s):

| Verificação | O que testa |
|---|---|
| (a) | HTTP 200 na URL raiz |
| (b) | HTTP 200 em `/login/index.php` |
| (c) | Presença da string `Moodle` no corpo da resposta |

**Interpretando a saída:**

- **`exit 0`** com `[✓]`: Moodle saudável — as 3 verificações passaram.
- **`exit 1`** com `[✗]` + diagnóstico: falhou após 3 tentativas. O script indica qual verificação específica falhou (`raiz`, `login` ou `conteudo`) e sugere comandos de troubleshooting (`docker compose logs`, `curl`, etc.).



## Infraestrutura AWS com Terraform

A infraestrutura está em `terraform/`, composta pela raiz (`versions.tf`, `main.tf`, `variables.tf`, `outputs.tf`) e por **3 módulos** em `terraform/modules/`:

| Módulo | Recursos provisionados |
|---|---|
| **`networking`** | VPC `10.0.0.0/16`, 2 subnets públicas + 2 privadas (AZs distintas), Internet Gateway, route table pública, Security Group `sg-app` (portas 80 e 22) e `sg-db` (porta 5432 apenas a partir do `sg-app`) |
| **`compute`** | Instância EC2 `t3.micro` (Amazon Linux 2023 via `data "aws_ami"`), `iam_instance_profile = "LabInstanceProfile"` (sem criar IAM), e `user_data.sh` injetado via `templatefile()` que instala Docker + Compose e sobe o Moodle no boot |
| **`database`** | `aws_db_subnet_group` (2 AZs privadas), `aws_db_instance` PostgreSQL 15 classe `db.t3.micro`, 20 GB, `storage_encrypted = true`, `publicly_accessible = false` |

Restrições do AWS Learn Lab respeitadas: nenhum recurso `aws_iam_*`, `aws_route53_*`, `aws_acm_*` ou `aws_cloudfront_*`; região `us-east-1`; DNS público da EC2 no lugar do Route 53. Detalhes em [`docs/aws-learn-lab-setup.md`](docs/aws-learn-lab-setup.md).

### Como aplicar o Terraform

```bash
# 0. Configure as credenciais temporárias do Learner Lab (aws configure / ~/.aws/credentials)
#    incluindo o aws_session_token. Valide com:
aws sts get-caller-identity

cd terraform

# 1. Crie seu arquivo de variáveis a partir do exemplo e edite os valores
cp terraform.tfvars.example terraform.tfvars
#    Em terraform.tfvars, defina ssh_allowed_cidr (SEU_IP/32) e as senhas.

# 2. Inicialize, formate e valide
terraform init
terraform fmt -check -recursive
terraform validate

# 3. Veja o plano e aplique
terraform plan
terraform apply          # confirme com "yes"

# 4. Obtenha a URL pública do Moodle
terraform output moodle_url
#    → http://ec2-XX-XX-XX-XX.compute-1.amazonaws.com
#    (o Moodle leva alguns minutos para concluir o bootstrap no primeiro boot)

# 5. Valide o Moodle na nuvem
cd ..
./scripts/health-check.sh "$(cd terraform && terraform output -raw moodle_url)"

# 6. Ao terminar, destrua para não gastar o crédito do Lab
cd terraform && terraform destroy
```

> A URL pública do Moodle é exposta pelo output `moodle_url` (e também em `ec2_public_dns`).
> Para a sequência completa de comandos e saídas esperadas, consulte o **[Guia do Terraform](docs/terraform-guide.md)**.



## CI/CD

O repositório inclui pipelines de GitHub Actions em `.github/workflows/`:

| Workflow | Gatilho | O que faz |
|---|---|---|
| [`terraform-validate.yml`](.github/workflows/terraform-validate.yml) | `push` / `pull_request` em `main` | Executa `terraform fmt -check` e `terraform validate` (falha listando arquivos com problemas de formatação) |
| [`docker-lint.yml`](.github/workflows/docker-lint.yml) | `push` / `pull_request` em `main` | Executa `hadolint` no `docker/Dockerfile` |
| [`terraform-plan.yml`](.github/workflows/terraform-plan.yml) | `pull_request` em `main` / `workflow_dispatch` | Roda `init` + `validate` + `plan -no-color`, comenta a saída na PR e falha se o plan der erro. Requer os secrets `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` e `AWS_SESSION_TOKEN` |
| [`health-check.yml`](.github/workflows/health-check.yml) | `workflow_dispatch` (input `moodle_url`) | Torna `health-check.sh` executável e o roda contra a URL informada |

> Cada step dos workflows contém um comentário explicativo descrevendo o que a etapa faz.



## Documentação

Toda a documentação de apoio está em `docs/`:

| Documento | Descrição |
|---|---|
| [`docs/architecture-design.md`](docs/architecture-design.md) | **Desenho técnico da solução entregue** (diagrama, componentes, segurança, escalabilidade e custo) — entregável obrigatório |
| [`docs/architecture-design-template.md`](docs/architecture-design-template.md) | Template base a partir do qual o `architecture-design.md` foi gerado |
| [`docs/architecture.md`](docs/architecture.md) | Arquitetura de referência da solução AWS (gabarito para professores/monitores) |
| [`docs/aws-learn-lab-setup.md`](docs/aws-learn-lab-setup.md) | Como obter credenciais temporárias do AWS Academy e as limitações do Learn Lab |
| [`docs/terraform-guide.md`](docs/terraform-guide.md) | Guia de referência dos comandos Terraform (`init`, `plan`, `apply`, `destroy`) |
| [`docs/troubleshooting.md`](docs/troubleshooting.md) | Problemas comuns (porta 8080, healthcheck do DB, credenciais expiradas, etc.) e soluções |
| [`docs/evaluation-rubric.md`](docs/evaluation-rubric.md) | Rubrica de avaliação com critérios e pontuações |
| [`docs/security-practices.md`](docs/security-practices.md) | Boas práticas de segurança (secrets, least privilege, estado do Terraform) |



## Testes

Os testes validam a estrutura e configuração do repositório usando **pytest** + **[Hypothesis](https://hypothesis.readthedocs.io/)** (property-based testing, 100 iterações por propriedade). Eles inspecionam o sistema de arquivos e **não** requerem infraestrutura AWS.

```bash
# Instale as dependências (se ainda não tiver)
pip install pytest hypothesis pyyaml

# Rode todos os testes a partir da raiz do repositório
pytest tests/ -v
```

Os testes cobrem, entre outros: extensões PHP obrigatórias no Dockerfile, ausência de credenciais literais no `docker-compose.yml`, padrões do `.gitignore`, estrutura dos módulos Terraform, comentários `# TODO:` nos arquivos de configuração, comentários nos steps dos workflows, seções do template de arquitetura e o comportamento do `health-check.sh`.



## Entrega da Prova do Segundo Bimestre (P2)

Mapa rápido dos entregáveis desta solução:

| Entregável | Onde está |
|---|---|
| 1. Docker local | [`docker/`](docker/) + screenshot em [`screenshots/`](screenshots/) |
| 2. Terraform (`networking`/`compute`/`database`) | [`terraform/`](terraform/) |
| 3. Documento de arquitetura (eliminatório) | [`docs/architecture-design.md`](docs/architecture-design.md) |
| 4. CI/CD `terraform-plan.yml` | [`.github/workflows/terraform-plan.yml`](.github/workflows/terraform-plan.yml) |
| 5. Kiro Spec | [`.kiro/specs/networking/`](.kiro/specs/networking/) |
| 6. Organização / testes | [`.gitignore`](.gitignore), `pytest -v`, commits semânticos |

As evidências em imagem (screenshots do Moodle, `terraform validate/plan`, Actions, Kiro Workflow e `pytest`) ficam em [`screenshots/`](screenshots/) — veja o [guia de screenshots](screenshots/README.md). O `entrega.md` (com os links) vai **apenas** no repositório da disciplina, em `entregas/provaSegundoBi/SEU-RA/`.

## Avaliação

A avaliação do desafio segue a rubrica detalhada em [`docs/evaluation-rubric.md`](docs/evaluation-rubric.md), que pontua infraestrutura provisionada, Moodle acessível, segurança, documentação e o desenho técnico de arquitetura.

> **Critério eliminatório:** a ausência do arquivo `docs/architecture-design.md` (gerado por você a partir de [`docs/architecture-design-template.md`](docs/architecture-design-template.md)) resulta em desclassificação automática, independentemente da pontuação nas demais categorias.
