#!/usr/bin/env bash
set -euo pipefail

# Runs updater and restarts the server only if manifests changed.

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." >/dev/null 2>&1 && pwd)"
cd "$ROOT"

STATE_DIR="$ROOT/.state"
mkdir -p "$STATE_DIR"
STATE_BEFORE="$STATE_DIR/manifests-before.txt"
STATE_AFTER="$STATE_DIR/manifests-after.txt"

# Helper: snapshot manifest hashes (best-effort)
snapshot_manifests() {
  local out="$1"
  local base="$ROOT/data/server/.DepotDownloader"
  if [[ ! -d "$base" ]]; then
    : > "$out"
    return 0
  fi
  find "$base" -maxdepth 1 -type f \( -name '*.manifest' -o -name '*.manifest.sha' -o -name 'depot.config' \) -print0 \
    | sort -z \
    | xargs -0 shasum -a 256 2>/dev/null \
    | sed 's|  | |' \
    > "$out" || true
}

snapshot_manifests "$STATE_BEFORE"

# Run updater
./run.sh update

snapshot_manifests "$STATE_AFTER"

if cmp -s "$STATE_BEFORE" "$STATE_AFTER"; then
  echo "No manifest changes detected. Not restarting server."
  exit 0
fi

echo "Update detected (manifests changed). Restarting server..."
./run.sh down
./run.sh up

echo "Done. Follow logs with: ./run.sh logs"
