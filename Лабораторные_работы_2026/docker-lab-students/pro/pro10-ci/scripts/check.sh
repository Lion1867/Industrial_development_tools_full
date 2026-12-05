#!/usr/bin/env bash
set -euo pipefail

url="${1:-http://127.0.0.1:5011/}"
response="$(curl --fail --silent --show-error --retry 20 --retry-delay 1 \
    --retry-connrefused --max-time 5 "$url")"

for user in Alice Bob Charlie; do
    if ! grep -Fq "<li>$user</li>" <<< "$response"; then
        printf 'Missing user: %s\n' "$user" >&2
        exit 1
    fi
done

printf 'HTTP check passed. Users: Alice, Bob, Charlie.\n'
