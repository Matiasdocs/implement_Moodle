# Evidências (screenshots)

Coloque aqui as capturas de tela exigidas pela prova e referencie os links no
`entrega.md` (no repositório da disciplina). Sugestão de nomes de arquivo:

| Arquivo sugerido | O que capturar | Entregável |
|---|---|---|
| `01-docker-moodle-localhost.png` | Navegador em `http://localhost:8080` com o Moodle + saída de `docker compose ps` | 1 |
| `02-terraform-validate.png` | Terminal com `terraform validate` bem-sucedido | 2 |
| `03-terraform-plan.png` | Terminal com `terraform plan` sem erros (resumo do plano) | 2 |
| `04-terraform-fmt.png` | Terminal com `terraform fmt -check -recursive` sem diferenças | 2 |
| `05-github-actions-plan.png` | Aba **Actions** com o workflow `Terraform Plan` concluído (verde) na PR | 4 |
| `06-kiro-workflow.png` | Interface do Kiro com um Workflow (`feature-pipeline` ou `investigate`) em execução/concluído | 5 |
| `07-pytest.png` | Terminal com `pytest -v` passando (64 passed) | 6 |
| `08-moodle-ec2.png` *(opcional)* | Moodle acessível pelo DNS público da EC2 após `terraform apply` | 2 |

## Como gerar cada evidência

```bash
# (1) Docker local
cd docker && cp .env.example .env && docker compose up -d && docker compose ps
# abra http://localhost:8080

# (2) Terraform
cd terraform
cp terraform.tfvars.example terraform.tfvars   # edite com seu IP e senhas
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan

# (6) Testes
pip install pytest hypothesis pyyaml
pytest tests/ -v
```

> Dica: mantenha os screenshots leves (PNG) e com o conteúdo legível. Eles são a
> prova de execução no seu ambiente — o professor confere por aqui.
