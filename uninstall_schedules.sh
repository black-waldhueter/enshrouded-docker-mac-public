#!/usr/bin/env bash
set -euo pipefail

LAUNCHD_DST="$HOME/Library/LaunchAgents"

launchctl unload "$LAUNCHD_DST/com.black-waldhueter.enshrouded.backup.plist" 2>/dev/null || true
launchctl unload "$LAUNCHD_DST/com.black-waldhueter.enshrouded.updatecheck.plist" 2>/dev/null || true

rm -f "$LAUNCHD_DST/com.black-waldhueter.enshrouded.backup.plist" \
      "$LAUNCHD_DST/com.black-waldhueter.enshrouded.updatecheck.plist"

echo "Removed launchd jobs."
