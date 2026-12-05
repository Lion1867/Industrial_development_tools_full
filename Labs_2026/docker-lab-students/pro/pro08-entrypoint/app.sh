#!/bin/sh
set -eu

if [ "$#" -gt 0 ]; then
    printf 'app.sh received %s argument(s)\n' "$#"
    for argument do
        printf 'argument: %s\n' "$argument"
    done
    exit 0
fi

stop_app() {
    if [ -n "${worker_pid:-}" ]; then
        kill "$worker_pid" 2>/dev/null || true
        wait "$worker_pid" 2>/dev/null || true
    fi
    printf 'SIGTERM received. Shutdown complete.\n'
    exit 0
}

# The disabled handler is used only to reproduce the unhandled-signal case.
if [ "${HANDLE_TERM:-1}" = 1 ]; then
    trap stop_app TERM
fi

sleep 3600 &
worker_pid=$!
printf 'app.sh PID=%s, worker PID=%s\n' "$$" "$worker_pid"
wait "$worker_pid"
