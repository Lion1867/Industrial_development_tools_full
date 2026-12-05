#!/usr/bin/env bash
# Упаковывает myapp, публикует архив и проверяет его после скачивания.
set -euo pipefail

VERSION=${1:-}
if [[ $# -ne 1 || ! $VERSION =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    printf 'Использование: %s <версия X.Y.Z>\n' "$0" >&2
    exit 2
fi
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

ART_USER=${ART_USER:-admin}
ART_URL=${ART_URL:-http://localhost:8081/artifactory}
ART_NAME="myapp-$VERSION.tar.gz"
destination="myapp-local/myapp/$VERSION/$ART_NAME"
PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
authorization=$(printf '%s' "$ART_USER:$PASSWORD" | base64 | tr -d '\n')

request() {
    local upload=$1
    shift
    if [[ -n ${ART_CONTAINER:-} ]]; then
        {
            printf '%s\n' "$authorization"
            if [[ -n $upload ]]; then cat "$upload"; fi
        } | docker exec -i "$ART_CONTAINER" bash -c '
            IFS= read -r authorization
            exec curl -sS --noproxy "*" --config <(printf "header = \"Authorization: Basic %s\"\n" "$authorization") "$@"
        ' curl "$@"
    elif [[ -n $upload ]]; then
        curl -sS --noproxy '*' --config <(printf 'header = "Authorization: Basic %s"\n' "$authorization") "$@" < "$upload"
    else
        curl -sS --noproxy '*' --config <(printf 'header = "Authorization: Basic %s"\n' "$authorization") "$@"
    fi
}

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/myapp"
cp myapp/main.py "$tmp/myapp/"
printf '%s\n' "$VERSION" > "$tmp/myapp/VERSION"
tar -czf "$tmp/$ART_NAME" -C "$tmp/myapp" .

if ! code=$(request "$tmp/$ART_NAME" -o /dev/null -w '%{http_code}' -T - "$ART_URL/$destination"); then
    printf 'Ошибка публикации: запрос к Artifactory не выполнен.\n' >&2
    exit 1
fi
if [[ $code != 201 ]]; then
    printf 'Ошибка публикации: HTTP %s\n' "$code" >&2
    exit 1
fi
printf 'Опубликовано: %s (HTTP %s)\n' "$destination" "$code"

if ! request '' -f "$ART_URL/$destination" > "$tmp/downloaded.tar.gz"; then
    printf 'Ошибка проверки: архив не удалось скачать.\n' >&2
    exit 1
fi
original=$(sha256sum < "$tmp/$ART_NAME" | cut -d ' ' -f1)
downloaded=$(sha256sum < "$tmp/downloaded.tar.gz" | cut -d ' ' -f1)
printf 'SHA-256 локального архива: %s\n' "$original"
printf 'SHA-256 скачанного архива: %s\n' "$downloaded"
if [[ $original != "$downloaded" ]]; then
    printf 'Ошибка проверки: SHA-256 не совпадает.\n' >&2
    exit 1
fi

mkdir -p releases downloaded
mv -- "$tmp/$ART_NAME" "releases/$ART_NAME"
mv -- "$tmp/downloaded.tar.gz" "downloaded/$ART_NAME"
printf 'Проверка SHA-256 пройдена.\n'
