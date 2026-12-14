#!/usr/bin/env bash
set -euo pipefail

# Installs launchd jobs for:
# - backups every 2 hours (keep max 5)
# - update check daily at 03:00

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
LAUNCHD_SRC="$ROOT/launchd"
LAUNCHD_DST="$HOME/Library/LaunchAgents"

mkdir -p "$LAUNCHD_DST" "$ROOT/logs"

for f in "$LAUNCHD_SRC"/*.plist; do
  base="$(basename "$f")"
  out="$LAUNCHD_DST/$base"
  sed "s|__PROJECT_ROOT__|$ROOT|g" "$f" > "$out"
  echo "Wrote: $out"

done

echo "Loading jobs..."
launchctl unload "$LAUNCHD_DST/com.black-waldhueter.enshrouded.backup.plist" 2>/dev/null || true
launchctl unload "$LAUNCHD_DST/com.black-waldhueter.enshrouded.updatecheck.plist" 2>/dev/null || true

launchctl load "$LAUNCHD_DST/com.black-waldhueter.enshrouded.backup.plist"
launchctl load "$LAUNCHD_DST/com.black-waldhueter.enshrouded.updatecheck.plist"

echo "Done."
echo "Backup log:    $ROOT/logs/launchd-backup.log"
echo "Update log:    $ROOT/logs/launchd-updatecheck.log"
