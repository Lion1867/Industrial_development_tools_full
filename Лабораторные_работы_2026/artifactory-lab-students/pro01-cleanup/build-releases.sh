#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
source_dir=$(mktemp -d)
trap 'rm -rf -- "$source_dir"' EXIT
mkdir -p releases
for version in 1.0.{0..4}; do
    printf "print('hello from myapp v%s')\n" "$version" > "$source_dir/main.py"
    printf '%s\n' "$version" > "$source_dir/VERSION"
    tar -czf "releases/myapp-$version.tar.gz" -C "$source_dir" .
    printf 'Собрано: myapp-%s.tar.gz\n' "$version"
done
