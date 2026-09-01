#!/bin/bash
# Entrypoint: optionally raise the egress firewall, guard the server modes,
# then exec the requested command.
set -euo pipefail

# Opt-in default-deny egress firewall for autonomous sessions.
# Requires NET_ADMIN (see the "yolo" service in docker-compose.yml).
if [ "${FIREWALL:-0}" = "1" ]; then
    sudo --preserve-env=FIREWALL_ALLOW_DOMAINS /usr/local/bin/init-firewall.sh
fi

# `opencode serve` / `opencode web` bound to a non-loopback address expose a
# server with full tool access to /workspace. Refuse to start one without
# HTTP basic auth (OpenCode reads OPENCODE_SERVER_PASSWORD).
if [ "${1:-}" = "opencode" ] && { [ "${2:-}" = "serve" ] || [ "${2:-}" = "web" ]; } \
   && [[ " $* " == *" --hostname 0.0.0.0 "* || " $* " == *" --hostname :: "* ]] \
   && [ -z "${OPENCODE_SERVER_PASSWORD:-}" ]; then
    echo "opencode-docker: refusing to start 'opencode $2' on all interfaces without OPENCODE_SERVER_PASSWORD" >&2
    exit 1
fi

exec "$@"
