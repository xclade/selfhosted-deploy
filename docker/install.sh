#!/usr/bin/env sh
# Xclade Enterprise Self-Hosted (BYOC) 1-Line Installer
# Usage:
#   curl -fsSL https://get.xclade.com | sh -s -- --pair xcl_pair_... --domain api.yourcompany.com
set -eu

PAIR_TOKEN=""
LICENSE_KEY=""
API_URL="https://api.xclade.com"
DOMAIN=""
IMAGE="public.ecr.aws/h2v5j9c0/xclade/store-enterprise:v3.0.0"
INSTALL_DIR="${XCLADE_INSTALL_DIR:-/opt/xclade-store}"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --pair)
      PAIR_TOKEN="$2"; shift 2 ;;
    --license-key)
      LICENSE_KEY="$2"; shift 2 ;;
    --api-url)
      API_URL="$2"; shift 2 ;;
    --domain)
      DOMAIN="$2"; shift 2 ;;
    --image)
      IMAGE="$2"; shift 2 ;;
    --dir)
      INSTALL_DIR="$2"; shift 2 ;;
    *)
      echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

if [ -z "$PAIR_TOKEN" ] && [ -z "$LICENSE_KEY" ]; then
  echo "ERROR: Pass --pair <XCLADE_PAIRING_TOKEN> (from app.xclade.com) or --license-key <XCLADE_LICENSE_KEY>." >&2
  exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
  echo "ERROR: Docker is required. Install Docker Engine first: https://docs.docker.com/engine/install/" >&2
  exit 1
fi

rand_hex() {
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -hex "$1"
  else
    od -An -N"$1" -tx1 /dev/urandom | tr -d ' \n'
  fi
}

mkdir -p "$INSTALL_DIR"
cd "$INSTALL_DIR"

if [ -n "$DOMAIN" ]; then
  SITE_ADDRESS="$DOMAIN"
  PUBLIC_BASE_URL="https://${DOMAIN}"
else
  SITE_ADDRESS=":80"
  PUBLIC_BASE_URL="http://localhost"
fi

if [ ! -f .env ]; then
  cat > .env <<EOF
XCLADE_IMAGE=${IMAGE}
XCLADE_API_URL=${API_URL}
XCLADE_PAIRING_TOKEN=${PAIR_TOKEN}
XCLADE_LICENSE_KEY=${LICENSE_KEY}
SITE_ADDRESS=${SITE_ADDRESS}
PUBLIC_BASE_URL=${PUBLIC_BASE_URL}
POSTGRES_PASSWORD=$(rand_hex 24)
JWT_SIGNING_KEY=$(rand_hex 24)
COOKIE_SECRET=$(rand_hex 24)
MASTER_ENCRYPTION_KEY=$(rand_hex 24)
SELF_HOSTED_LOCAL_UPLOADS=true
EOF
  chmod 600 .env
  echo "==> Generated encrypted runtime secrets in ${INSTALL_DIR}/.env"
else
  echo "==> Reusing existing ${INSTALL_DIR}/.env (preserving encryption keys & DB password)"
fi

cat > Caddyfile <<'EOF'
{$SITE_ADDRESS::80} {
	encode zstd gzip
	reverse_proxy store:8080
}
EOF

SCRIPT_DIR="$(dirname "$0")"
if [ -f "${SCRIPT_DIR}/docker-compose.selfhosted.yml" ]; then
  cp "${SCRIPT_DIR}/docker-compose.selfhosted.yml" ./docker-compose.yml
else
  curl -fsSL "https://cdn.xclade.com/selfhosted/docker-compose.selfhosted.yml" -o ./docker-compose.yml
fi

echo "==> Pulling ${IMAGE} and starting PostgreSQL 17, Redis 7, Caddy, and Xclade Store..."
docker compose pull
docker compose up -d

echo ""
echo "==> Xclade Enterprise Self-Hosted is booting!"
echo "    API / GraphQL: ${PUBLIC_BASE_URL}/graphql"
echo "    Admin Console: ${PUBLIC_BASE_URL}/app  (sign in with Xclade OAuth)"
echo "    Logs:          cd ${INSTALL_DIR} && docker compose logs -f store"
