#!/usr/bin/env bash
# Keyless smoke test for the opencode-docker image. Nothing here calls a model.
set -euo pipefail
IMG=${IMG:-opencode-docker}

echo "== version"
docker run --rm "$IMG" opencode --version

echo "== runs as non-root"
test "$(docker run --rm "$IMG" id -u)" = "1000"

echo "== managed config disables autoupdate"
docker run --rm "$IMG" cat /etc/opencode/opencode.json | grep -q '"autoupdate": false'

echo "== provider from env var"
# Capture instead of piping into head/grep -q: an early-exiting consumer sends
# opencode a SIGPIPE mid-list, which fails the pipeline under pipefail.
models=$(docker run --rm -e OPENROUTER_API_KEY=placeholder "$IMG" opencode models openrouter)
grep -q '^openrouter/' <<< "$models"

echo "== server: basic auth + health"
cid=$(docker run -d -e OPENCODE_SERVER_PASSWORD=smoke -p 127.0.0.1:4096:4096 "$IMG" \
  opencode serve --hostname 0.0.0.0 --port 4096)
trap 'docker rm -f "$cid" >/dev/null' EXIT
for _ in $(seq 1 30); do
  curl -fsS -u opencode:smoke http://127.0.0.1:4096/global/health >/dev/null 2>&1 && break
  sleep 1
done
test "$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:4096/global/health)" = "401"
curl -fsS -u opencode:smoke http://127.0.0.1:4096/global/health | grep -q '"healthy":true'

echo "== all smoke checks passed"
