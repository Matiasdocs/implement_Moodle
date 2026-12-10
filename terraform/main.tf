# =============================================================================
# main.tf (raiz) — Composição dos três módulos da solução
#
# Fluxo de dependências:
#   networking → database → compute
# A EC2 (compute) depende do endpoint do RDS (database), que por sua vez depende
# das subnets privadas e do security group criados em networking. O Terraform
# resolve essa ordem automaticamente pelas referências entre módulos.
# =============================================================================

# -----------------------------------------------------------------------------
# Módulo networking — VPC, subnets, IGW, route tables e security groups
# -----------------------------------------------------------------------------
module "networking" {
  source = "./modules/networking"

  project_name         = var.project_name
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  ssh_allowed_cidr     = var.ssh_allowed_cidr
}

# -----------------------------------------------------------------------------
# Módulo database — RDS PostgreSQL privado + DB Subnet Group (2 AZs)
# -----------------------------------------------------------------------------
module "database" {
  source = "./modules/database"

  project_name         = var.project_name
  private_subnet_ids   = module.networking.private_subnet_ids
  db_security_group_id = module.networking.db_security_group_id
  engine_version       = var.db_engine_version
  instance_class       = var.db_instance_class
  allocated_storage    = var.db_allocated_storage
  db_name              = var.db_name
  db_username          = var.db_username
  db_password          = var.db_password
}

# -----------------------------------------------------------------------------
# Módulo compute — EC2 com Docker + Moodle (user_data) na subnet pública
# -----------------------------------------------------------------------------
module "compute" {
  source = "./modules/compute"

  project_name              = var.project_name
  public_subnet_id          = module.networking.public_subnet_ids[0]
  app_security_group_id     = module.networking.app_security_group_id
  iam_instance_profile_name = var.iam_instance_profile_name
  instance_type             = var.instance_type
  key_name                  = var.key_name
  root_volume_size          = var.root_volume_size

  # Parâmetros de conexão com o banco, consumidos pelo user_data.sh
  db_host     = module.database.db_host
  db_port     = module.database.db_port
  db_name     = var.db_name
  db_user     = var.db_username
  db_password = var.db_password

  # Parâmetros da aplicação Moodle
  moodle_admin_user     = var.moodle_admin_user
  moodle_admin_password = var.moodle_admin_password
  moodle_site_name      = var.moodle_site_name
}

# TODO: (melhoria opcional) adicionar um módulo de observabilidade (CloudWatch
# Agent / alarmes) quando o Learner Lab permitir, para monitorar CPU e logs da EC2.
