#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." >/dev/null 2>&1 && pwd)"
cd "$ROOT"

# Basic healthcheck: container state + last known good log lines.

echo "=== compose ps ==="
docker compose ps || true

echo
echo "=== recent logs (tail 200) ==="
docker compose logs --tail=200 enshrouded 2>/dev/null || true

echo
echo "=== runtime log file (tail 200) ==="
if [[ -f "$ROOT/data/server/enshrouded_container_runtime.log" ]]; then
  tail -n 200 "$ROOT/data/server/enshrouded_container_runtime.log" || true
else
  echo "(missing) data/server/enshrouded_container_runtime.log"
fi

echo
echo "=== health signals ==="
if docker compose ps --status running --services 2>/dev/null | grep -qx 'enshrouded'; then
  echo "OK: container is running"
else
  echo "WARN: container not running"
fi

if [[ -f "$ROOT/data/server/enshrouded_container_runtime.log" ]] && grep -q "Server connected to Steam successfully" "$ROOT/data/server/enshrouded_container_runtime.log"; then
  echo "OK: Steam connected (found in runtime log)"
else
  echo "WARN: Steam connected message not found (yet)"
fi
