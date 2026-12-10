# =============================================================================
# modules/networking/main.tf — VPC, subnets, IGW, route tables e security groups
#
# Topologia (restrições do AWS Learner Lab, região us-east-1):
#   - 1 VPC (CIDR configurável)
#   - 2+ subnets públicas em AZs distintas (a EC2 fica na primeira)
#   - 2+ subnets privadas em AZs distintas (exigidas pelo DB Subnet Group do RDS)
#   - Internet Gateway + Route Table pública (0.0.0.0/0 -> IGW)
#   - sg-app: HTTP 80 (todos) e SSH 22 (apenas seu IP); egresso liberado
#   - sg-db : PostgreSQL 5432 apenas a partir do sg-app
# =============================================================================

# Descobre dinamicamente as AZs disponíveis na região para distribuir as subnets.
data "aws_availability_zones" "available" {
  state = "available"
}

# -----------------------------------------------------------------------------
# VPC
# -----------------------------------------------------------------------------
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

# -----------------------------------------------------------------------------
# Subnets públicas (uma por AZ) — hospedam a EC2 com IP público automático
# -----------------------------------------------------------------------------
resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public-${count.index + 1}"
    Tier = "public"
  }
}

# -----------------------------------------------------------------------------
# Subnets privadas (uma por AZ) — hospedam o RDS, sem rota para a internet
# -----------------------------------------------------------------------------
resource "aws_subnet" "private" {
  count = length(var.private_subnet_cidrs)

  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = data.aws_availability_zones.available.names[count.index]

  tags = {
    Name = "${var.project_name}-private-${count.index + 1}"
    Tier = "private"
  }
}

# -----------------------------------------------------------------------------
# Internet Gateway — saída para a internet das subnets públicas
# -----------------------------------------------------------------------------
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

# -----------------------------------------------------------------------------
# Route Table pública — rota default (0.0.0.0/0) apontando para o IGW
# -----------------------------------------------------------------------------
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

# Associa cada subnet pública à route table pública
resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# -----------------------------------------------------------------------------
# Security Group da aplicação (EC2 / Moodle)
#   Ingresso: 80 (HTTP, todos) e 22 (SSH, apenas ssh_allowed_cidr)
#   Egresso : todo o tráfego liberado
# -----------------------------------------------------------------------------
resource "aws_security_group" "app" {
  name        = "${var.project_name}-sg-app"
  description = "SG da EC2 Moodle: HTTP publico e SSH restrito"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP de qualquer origem"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH restrito ao IP do aluno"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  egress {
    description = "Saida liberada"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-sg-app"
  }
}

# -----------------------------------------------------------------------------
# Security Group do banco (RDS)
#   Ingresso: 5432 apenas a partir do SG da aplicação (menor privilégio)
#   Egresso : liberado (respostas e atualizações internas)
# -----------------------------------------------------------------------------
resource "aws_security_group" "db" {
  name        = "${var.project_name}-sg-db"
  description = "SG do RDS: PostgreSQL 5432 apenas do sg-app"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "PostgreSQL apenas a partir do sg-app"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }

  egress {
    description = "Saida liberada"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-sg-db"
  }
}

# TODO: (melhoria opcional) para egresso de menor privilégio no RDS, substituir
# a regra "-1" por saídas específicas, e adicionar uma NAT Gateway caso as
# subnets privadas precisem baixar atualizações (custo extra no Learner Lab).
