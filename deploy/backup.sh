#!/bin/bash
set -euo pipefail
cd /opt/cookustom/deploy
bucket=${1:?Specify the Terraform backup_bucket output}
umask 077
dump=$(mktemp)
trap 'rm -f "$dump"' EXIT
docker compose exec -T db pg_dump -U cookustom -Fc cookustom > "$dump"
docker compose exec -T db pg_restore --list < "$dump" > /dev/null
/snap/bin/aws s3 cp "$dump" "s3://$bucket/postgres/$(date -u +%FT%H%M%SZ).dump" --region eu-west-1 --only-show-errors
