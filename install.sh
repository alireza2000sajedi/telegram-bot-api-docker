#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: Run this script as root: sudo ./install.sh" >&2
  exit 1
fi

if [[ ! -f .env ]]; then
  cp .env.example .env
  chmod 600 .env
  echo "Created .env from .env.example. Edit DOMAIN, TELEGRAM_API_ID and TELEGRAM_API_HASH, then run sudo ./install.sh again."
  exit 0
fi

# Load the simple KEY=value environment file used by this project.
set -a
# shellcheck disable=SC1091
source .env
set +a

for key in DOMAIN TELEGRAM_API_ID TELEGRAM_API_HASH; do
  value="${!key:-}"
  if [[ -z "$value" || "$value" == "CHANGE_ME" || "$value" == "YOUR_API_ID" || "$value" == "YOUR_API_HASH" ]]; then
    echo "ERROR: Set a valid $key in .env" >&2
    exit 1
  fi
done

if [[ ! "$DOMAIN" =~ ^[A-Za-z0-9.-]+$ ]]; then
  echo "ERROR: DOMAIN must be a hostname, e.g. telegram-api.example.com" >&2
  exit 1
fi

# This installer intentionally supports Ubuntu LTS only.
if [[ ! -r /etc/os-release ]]; then
  echo "ERROR: Cannot identify Linux distribution." >&2
  exit 1
fi
# shellcheck disable=SC1091
source /etc/os-release
if [[ "${ID:-}" != "ubuntu" ]]; then
  echo "ERROR: Automatic Docker installation currently supports Ubuntu. Install Docker Engine and Compose Plugin manually on ${ID:-this OS}." >&2
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ca-certificates curl

# Configure Docker's official APT repository. This is safe to re-run.
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

ARCH="$(dpkg --print-architecture)"
CODENAME="${VERSION_CODENAME:-}"
if [[ -z "$CODENAME" ]]; then
  echo "ERROR: Cannot determine Ubuntu VERSION_CODENAME." >&2
  exit 1
fi

cat > /etc/apt/sources.list.d/docker.sources <<REPO
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${CODENAME}
Components: stable
Architectures: ${ARCH}
Signed-By: /etc/apt/keyrings/docker.asc
REPO

apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker

docker --version
docker compose version

# Restrict the secrets file permissions even if it already existed.
chmod 600 .env

# Validate the rendered Compose configuration before building.
docker compose config -q

echo "Building official Telegram Bot API and starting the services. The first C++ build may take several minutes and use significant CPU/RAM."
docker compose up -d --build

echo
docker compose ps

echo
echo "Deployment started. Follow logs with: cd '${PROJECT_DIR}' && docker compose logs -f --tail=200 telegram-bot-api caddy"
echo "API base URL: https://${DOMAIN}"
echo "Note: complete the Bot API migration (logOut from api.telegram.org) before switching the production bot to this server."
