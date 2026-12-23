#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
umask 077
set -C
{
  printf 'API_DOMAIN=%s\n' "${1:?Provide the API domain}"
  echo 'FRONTEND_ORIGINS=https://cookustom.com'
  for key in POSTGRES_PASSWORD APP_PASSWORD JWT_SECRET_KEY; do
    secret=$(openssl rand -hex 32)
    printf '%s=%s\n' "$key" "$secret"
  done
} > .env
