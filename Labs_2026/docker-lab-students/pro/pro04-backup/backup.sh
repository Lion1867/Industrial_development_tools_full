#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
umask 077
mkdir -p backups

stamp=$(date -u +%Y%m%dT%H%M%S.%NZ)
archive="backups/mydb_${stamp}.dump"
partial=$(mktemp backups/.mydb.XXXXXX)
trap 'rm -f -- "$partial"' EXIT

docker compose exec -T db sh -ec '
    exec pg_dump --username="$POSTGRES_USER" --dbname=mydb --format=custom
' > "$partial"

docker compose exec -T db pg_restore --list < "$partial" > /dev/null
ln -T -- "$partial" "$archive"
printf '%s\n' "$archive"
