#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
LOGDIR="$ROOT/logs"
mkdir -p "$LOGDIR"
TS="$(date +%Y%m%d-%H%M%S)"
OUT="$LOGDIR/cleanup-project-$TS.log"

{
  echo "=== CLEANUP NEW PROJECT $TS ==="
  cd "$ROOT"

  echo "[1/6] Stop compose stack"
  docker compose down --remove-orphans || true

  echo "[2/6] Remove one-shot run leftovers"
  docker ps -a --format '{{.Names}}' \
    | grep -E '^enshrouded-docker-macmini-public-enshrouded-run-|^enshrouded-docker-mac-public-enshrouded-run-|^option-a-wine64-enshrouded-run-' \
    | xargs -r docker rm -f || true

  echo "[3/6] Remove fixed-name container if present"
  docker rm -f enshrouded-m4 2>/dev/null || true
  docker rm -f enshrouded-mac 2>/dev/null || true

  echo "[4/6] Remove dangling images/cache"
  docker image prune -f || true
  docker builder prune -f || true

  echo "[5/6] Optional local logs cleanup"
  find "$LOGDIR" -type f -name '*.log' -delete 2>/dev/null || true

  echo "[6/6] Status"
  docker ps -a --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}' | grep -E 'enshrouded|NAME' || true

  echo "=== DONE ==="
} | tee "$OUT"

echo "Wrote: $OUT"
