#!/usr/bin/env bash
# Оставляет две последние версии myapp.
set -euo pipefail

ART_URL=${ART_URL:-http://localhost:8081/artifactory}
ART_USER=${ART_USER:-admin}
REPO=myapp-local
KEEP=2

case ${1:---dry-run} in
  --dry-run) apply=false ;;
  --apply) apply=true ;;
  *) printf 'Использование: %s [--dry-run|--apply]\n' "$0" >&2; exit 2 ;;
esac
if [[ -z ${ART_PASSWORD:-} ]]; then
  read -rsp 'Пароль Artifactory: ' ART_PASSWORD
  printf '\n' >&2
fi
if [[ -z $ART_PASSWORD || $ART_PASSWORD == *$'\n'* || $ART_USER == *$'\n'* ]]; then
  printf 'Укажите непустой пароль без перевода строки.\n' >&2
  exit 2
fi

request() {
  local credentials="$ART_USER:$ART_PASSWORD"
  credentials=${credentials//\\/\\\\}
  credentials=${credentials//\"/\\\"}
  if [[ -n ${ART_CONTAINER:-} ]]; then
    printf 'user = "%s"\n' "$credentials" |
      docker exec -i "$ART_CONTAINER" curl -fsS --noproxy '*' --config - "$@"
  else
    curl -fsS --noproxy '*' --config <(printf 'user = "%s"\n' "$credentials") "$@"
  fi
}

list=$(request "$ART_URL/api/storage/$REPO/myapp/")
versions=$(printf '%s\n' "$list" | python3 -c '
import json, re, sys
children = json.load(sys.stdin)["children"]
for child in children:
    uri = child["uri"]
    if child["folder"] is True and re.fullmatch(r"/[0-9]+\.[0-9]+\.[0-9]+", uri):
        print(uri[1:])
' | sort -t . -k1,1n -k2,2n -k3,3n)

total=0
if [[ -n $versions ]]; then
  total=$(printf '%s\n' "$versions" | wc -l | tr -d '[:space:]')
fi
printf 'Найдено версий: %s. Сохраняем до %s последних.\n' "$total" "$KEEP"
if (( total <= KEEP )); then
  printf 'Удалять нечего.\n'
  exit 0
fi

to_delete=$(printf '%s\n' "$versions" | head -n "$((total - KEEP))")
while IFS= read -r version; do
  if $apply; then
    request -X DELETE -o /dev/null "$ART_URL/$REPO/myapp/$version/"
    printf 'Удалено: %s\n' "$version"
  else
    printf 'Будет удалено: %s\n' "$version"
  fi
done <<< "$to_delete"
