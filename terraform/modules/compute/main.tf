# =============================================================================
# modules/compute/main.tf — Instância EC2 que roda o Moodle em Docker
#
# A instância sobe na subnet pública, usa o instance profile do Learner Lab
# (LabInstanceProfile — não cria roles IAM) e executa o user_data.sh no boot,
# que instala Docker + Compose v2 e sobe o Moodle conectado ao RDS.
# =============================================================================

# Descobre a AMI mais recente do Amazon Linux 2023 (x86_64) publicada pela AWS.
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# -----------------------------------------------------------------------------
# Instância EC2
# -----------------------------------------------------------------------------
resource "aws_instance" "moodle" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = var.instance_type
  subnet_id                   = var.public_subnet_id
  vpc_security_group_ids      = [var.app_security_group_id]
  associate_public_ip_address = true
  iam_instance_profile        = var.iam_instance_profile_name
  key_name                    = var.key_name

  # Renderiza o script de inicialização injetando os parâmetros do banco/Moodle.
  user_data = templatefile("${path.module}/user_data.sh", {
    db_host               = var.db_host
    db_port               = var.db_port
    db_name               = var.db_name
    db_user               = var.db_user
    db_password           = var.db_password
    moodle_admin_user     = var.moodle_admin_user
    moodle_admin_password = var.moodle_admin_password
    moodle_site_name      = var.moodle_site_name
  })

  # Recria a instância se o conteúdo do user_data mudar.
  user_data_replace_on_change = true

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name = "${var.project_name}-ec2"
  }
}

# TODO: (melhoria opcional) anexar um Elastic IP (aws_eip) para que o endereço
# público não mude a cada stop/start da instância.
