#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
LOGDIR="$ROOT/logs"
mkdir -p "$LOGDIR"

usage() {
  cat <<'EOF'
Usage: ./run.sh <command>

Commands:
  update      Download/update server files via DepotDownloader
  build       Build server image
  up          Start server container
  logs        Follow server logs
  down        Stop/remove server container
  status      Show status
  clean       Remove one-shot compose-run leftovers
  all         update + build + up + logs
EOF
}

cd "$ROOT"
cmd="${1:-}"
[[ -z "$cmd" ]] && { usage; exit 1; }

case "$cmd" in
  update) docker compose --profile manual run --rm enshrouded-update 2>&1 | tee -a "$LOGDIR/update.log" ;;
  build) docker compose build --pull 2>&1 | tee -a "$LOGDIR/build.log" ;;
  up) docker compose up -d 2>&1 | tee -a "$LOGDIR/up.log" ;;
  logs) docker compose logs -f --tail=300 enshrouded 2>&1 | tee -a "$LOGDIR/runtime.log" ;;
  down) docker compose down 2>&1 | tee -a "$LOGDIR/down.log" ;;
  status)
    {
      docker compose ps
      echo
      docker ps -a --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}' | grep -i enshrouded || true
    } | tee -a "$LOGDIR/status.log"
    ;;
  clean)
    docker ps -a --format '{{.Names}}' | grep -E '^enshrouded-docker-macmini-public-enshrouded-run-|^option-a-wine64-enshrouded-run-' | xargs -r docker rm -f \
      2>&1 | tee -a "$LOGDIR/clean.log"
    ;;
  all)
    docker compose --profile manual run --rm enshrouded-update 2>&1 | tee -a "$LOGDIR/update.log"
    docker compose build --pull 2>&1 | tee -a "$LOGDIR/build.log"
    docker compose up -d 2>&1 | tee -a "$LOGDIR/up.log"
    docker compose logs -f --tail=300 enshrouded 2>&1 | tee -a "$LOGDIR/runtime.log"
    ;;
  *) usage; exit 1 ;;
esac
