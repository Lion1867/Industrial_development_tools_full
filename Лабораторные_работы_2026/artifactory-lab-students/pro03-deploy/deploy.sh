#!/usr/bin/env bash
# Находит последнюю номерную версию myapp и разворачивает её в deploy/.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

ART_USER=${ART_USER:-admin}
ART_URL=${ART_URL:-http://localhost:8081/artifactory}
REPO=myapp-local
if [[ -z ${ART_PASSWORD:-} ]]; then
    read -rsp 'Пароль Artifactory: ' ART_PASSWORD
    printf '\n' >&2
fi
auth=$(printf '%s' "$ART_USER:$ART_PASSWORD" | base64 | tr -d '\n')

request() {
    if [[ -n ${ART_CONTAINER:-} ]]; then
        printf 'header = "Authorization: Basic %s"\n' "$auth" |
            docker exec -i "$ART_CONTAINER" curl -fsS --noproxy '*' --config - "$@"
    else
        curl -fsS --noproxy '*' --config <(printf 'header = "Authorization: Basic %s"\n' "$auth") "$@"
    fi
}

versions=$(request "$ART_URL/api/storage/$REPO/myapp/" |
    jq -r '.children[] | select(.folder == true) | .uri |
      select(test("^/[0-9]+[.][0-9]+[.][0-9]+$")) | ltrimstr("/")' |
    sort -t . -k1,1n -k2,2n -k3,3n)
latest=$(printf '%s\n' "$versions" | tail -n 1)
if [[ -z $latest ]]; then
    printf 'В Artifactory нет номерных версий myapp.\n' >&2
    exit 1
fi
printf 'Последняя версия: %s\n' "$latest"

work=$(mktemp -d .deploy-work.XXXXXX)
trap 'rm -rf -- "$work"' EXIT
file="myapp-$latest.tar.gz"
request "$ART_URL/$REPO/myapp/$latest/$file" > "$work/$file"
mkdir "$work/unpacked"

# В учебном архиве ожидаются только main.py и VERSION.
python3 - "$work/$file" <<'PY'
import sys
import tarfile

with tarfile.open(sys.argv[1], "r:gz") as archive:
    entries = [item for item in archive if not (item.name in (".", "./") and item.isdir())]
    names = [item.name.removeprefix("./") for item in entries]
    if sorted(names) != ["VERSION", "main.py"] or not all(item.isfile() for item in entries):
        sys.exit("Архив не соответствует структуре myapp.")
PY
tar -xzf "$work/$file" -C "$work/unpacked"
if [[ $(cat "$work/unpacked/VERSION") != "$latest" ]]; then
    printf 'Версия в архиве не совпадает с версией в Artifactory.\n' >&2
    exit 1
fi

if [[ -e deploy || -L deploy ]]; then
    mv -T -- deploy "$work/previous"
fi
if ! mv -T -- "$work/unpacked" deploy; then
    if [[ -e $work/previous || -L $work/previous ]]; then
        mv -T -- "$work/previous" deploy || trap - EXIT
    fi
    exit 1
fi
printf 'Развёрнута версия: %s\n' "$(cat deploy/VERSION)"
