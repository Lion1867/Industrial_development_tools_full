#!/usr/bin/env bash
# Публикация, деплой и проверка версии приложения.
set -euo pipefail

version="${1:?Использование: ./pipeline.sh <версия>}"
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

publish_dir=../pro02-publish
deploy_dir=../pro03-deploy
source_version_file="$publish_dir/myapp/VERSION"

printf 'Этап 1 - публикация %s\n' "$version"
if [[ ! -r $source_version_file || ! -r $publish_dir/myapp/main.py ]]; then
    printf 'Ошибка публикации. Подготовьте main.py и VERSION в папке myapp.\n' >&2
    exit 1
fi
source_version=$(<"$source_version_file")
if [[ $source_version != "$version" ]]; then
    printf 'Ошибка публикации. Версия %s не подготовлена. В myapp/VERSION указана %s.\n' \
        "$version" "$source_version" >&2
    exit 1
fi
"$publish_dir/publish.sh" "$version"

printf 'Этап 2 - деплой\n'
"$deploy_dir/deploy.sh"

printf 'Этап 3 - проверка\n'
actual=$(<"$deploy_dir/deploy/VERSION")
if [[ $actual != "$version" ]]; then
    printf 'Ошибка проверки. Запрошена версия %s, развёрнута %s.\n' "$version" "$actual" >&2
    exit 1
fi
printf 'В продуктиве версия %s\n' "$actual"
