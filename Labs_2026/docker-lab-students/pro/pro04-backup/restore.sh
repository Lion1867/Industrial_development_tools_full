#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || ! -f $1 || ! -r $1 ]]; then
    printf 'Использование: %s <файл.dump>\n' "$0" >&2
    exit 2
fi
archive=$(realpath -- "$1")
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

docker compose exec -T db pg_restore --list < "$archive" > /dev/null
docker compose exec -T db sh -ec '
    exec pg_restore --username="$POSTGRES_USER" --dbname=mydb \
        --clean --if-exists --single-transaction --no-owner --no-privileges
' < "$archive"
printf 'База mydb восстановлена из %s\n' "$(basename -- "$archive")"
