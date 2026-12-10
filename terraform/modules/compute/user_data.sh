#!/bin/bash
# =============================================================================
# user_data.sh — Inicialização da EC2 (Amazon Linux 2023)
#
# ATENÇÃO: este arquivo é um TEMPLATE renderizado pelo Terraform via
# templatefile() (modules/compute/main.tf). Os marcadores $${...} abaixo são
# substituídos por valores reais em tempo de apply. Por isso, todas as
# variáveis de SHELL usam a forma sem chaves ($VAR), evitando conflito com a
# interpolação do templatefile.
#
# O que este script faz no boot da instância:
#   1. Instala o Docker Engine e habilita o serviço.
#   2. Instala o plugin Docker Compose v2.
#   3. Gera /opt/moodle/.env e /opt/moodle/docker-compose.yml.
#   4. Sobe o Moodle (imagem oficial bitnami/moodle) conectado ao RDS com
#      `docker compose up -d`.
# =============================================================================
set -euo pipefail

# Centraliza o log da inicialização para facilitar o troubleshooting.
exec > /var/log/user-data.log 2>&1
echo "[user-data] Início em $(date -u)"

# -----------------------------------------------------------------------------
# 1. Instala o Docker Engine (24+) e habilita no boot
# -----------------------------------------------------------------------------
dnf update -y
dnf install -y docker
systemctl enable --now docker
usermod -aG docker ec2-user || true
echo "[user-data] Docker instalado: $(docker --version)"

# -----------------------------------------------------------------------------
# 2. Instala o Docker Compose v2 (plugin da CLI)
# -----------------------------------------------------------------------------
mkdir -p /usr/local/lib/docker/cli-plugins
curl -fsSL \
  "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64" \
  -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose
echo "[user-data] Compose instalado: $(docker compose version)"

# -----------------------------------------------------------------------------
# 3. Gera o .env (segredos) e o docker-compose.yml em /opt/moodle
#    Os valores vêm do Terraform (RDS endpoint, credenciais, etc.).
# -----------------------------------------------------------------------------
mkdir -p /opt/moodle
cd /opt/moodle

cat > .env <<'MOODLE_ENV'
MOODLE_DATABASE_TYPE=pgsql
MOODLE_DATABASE_HOST=${db_host}
MOODLE_DATABASE_PORT_NUMBER=${db_port}
MOODLE_DATABASE_NAME=${db_name}
MOODLE_DATABASE_USER=${db_user}
MOODLE_DATABASE_PASSWORD=${db_password}
MOODLE_USERNAME=${moodle_admin_user}
MOODLE_PASSWORD=${moodle_admin_password}
MOODLE_SITE_NAME=${moodle_site_name}
ALLOW_EMPTY_PASSWORD=no
MOODLE_SKIP_BOOTSTRAP=no
MOODLE_EMAIL=admin@example.com
MOODLE_REVERSEPROXY=yes
MOODLE_ENV
chmod 600 /opt/moodle/.env

cat > docker-compose.yml <<'MOODLE_COMPOSE'
# docker-compose.yml gerado na EC2 pelo user_data.sh
# O Moodle (imagem oficial bitnami) conecta-se ao RDS PostgreSQL definido no .env.
services:
  moodle:
    image: bitnami/moodle:4.1
    restart: unless-stopped
    ports:
      - "80:8080"
    env_file:
      - .env
    volumes:
      - moodle_data:/bitnami/moodle
      - moodledata_data:/bitnami/moodledata

volumes:
  moodle_data:
  moodledata_data:
MOODLE_COMPOSE

# -----------------------------------------------------------------------------
# 4. Sobe o Moodle. Pequena espera para o daemon Docker ficar pronto.
# -----------------------------------------------------------------------------
sleep 5
docker compose up -d
echo "[user-data] docker compose up -d executado. Containers:"
docker compose ps

echo "[user-data] Fim em $(date -u). O Moodle pode levar alguns minutos para concluir o bootstrap."

# TODO: (melhoria opcional) adicionar verificação de saúde pós-boot e enviar o
# resultado para o CloudWatch Logs; hoje o log fica apenas em /var/log/user-data.log.
