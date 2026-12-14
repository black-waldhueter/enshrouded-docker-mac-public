#!/usr/bin/env bash
set -euo pipefail

# Creates a compressed backup of persistent server data.
# Keeps only the newest N backups (default: 5).

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." >/dev/null 2>&1 && pwd)"
DATA_DIR="$ROOT/data"
BACKUP_DIR="$ROOT/backups"
KEEP_MAX="${KEEP_MAX:-5}"

mkdir -p "$BACKUP_DIR" "$DATA_DIR/persistentdata"

TS="$(date +%Y%m%d-%H%M%S)"
OUT="$BACKUP_DIR/enshrouded-backup-$TS.tgz"

# What to include (avoid huge payloads; focus on persistence + config)
INCLUDE=(
  "persistentdata"
)

# Optional config file if present
if [[ -f "$DATA_DIR/server/enshrouded_server.json" ]]; then
  INCLUDE+=("server/enshrouded_server.json")
fi

( cd "$DATA_DIR" && tar -czf "$OUT" "${INCLUDE[@]}" )

echo "Created: $OUT"

# Prune old backups
count=0
while IFS= read -r f; do
  count=$((count+1))
  if (( count > KEEP_MAX )); then
    rm -f -- "$f"
    echo "Pruned: $f"
  fi
done < <(ls -1t "$BACKUP_DIR"/enshrouded-backup-*.tgz 2>/dev/null || true)
