#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
ART_URL=${ART_URL:-http://localhost:8081/artifactory}
ART_USER=${ART_USER:-admin}
if [[ -z ${ART_PASSWORD:-} ]]; then
    read -rsp 'Пароль Artifactory: ' ART_PASSWORD
    printf '\n' >&2
fi
if [[ -z $ART_PASSWORD || $ART_PASSWORD == *$'\n'* || $ART_USER == *$'\n'* ]]; then
    printf 'Укажите непустой пароль без перевода строки.\n' >&2
    exit 2
fi

authorization=$(printf '%s' "$ART_USER:$ART_PASSWORD" | base64 | tr -d '\n')
for version in 1.0.{0..4}; do
    archive="releases/myapp-$version.tar.gz"
    url="$ART_URL/myapp-local/myapp/$version/${archive##*/}"
    [[ -s $archive ]] || { printf 'Нет архива %s\n' "$archive" >&2; exit 1; }

    if [[ -n ${ART_CONTAINER:-} ]]; then
        response=$(
            { printf '%s\n' "$authorization"; cat "$archive"; } |
                docker exec -i "$ART_CONTAINER" bash -c '
                    IFS= read -r authorization
                    exec curl -sS --noproxy "*" --config <(printf "header = \"Authorization: Basic %s\"\n" "$authorization") "$@"
                ' artifact -o /dev/null -w '%{http_code}' -T - "$url"
        )
    else
        response=$(curl -sS --noproxy '*' \
            --config <(printf 'header = "Authorization: Basic %s"\n' "$authorization") \
            -o /dev/null -w '%{http_code}' -T "$archive" "$url")
    fi

    if [[ $response != 201 && $response != 200 ]]; then
        printf 'Публикация %s остановлена. HTTP %s.\n' "$version" "$response" >&2
        exit 1
    fi
    printf 'Опубликовано: %s (HTTP %s)\n' "$version" "$response"
done
