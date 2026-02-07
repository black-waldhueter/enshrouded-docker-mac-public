#!/usr/bin/env bash
set -euo pipefail

INSTALL_DIR=/mnt/enshrouded/server
mkdir -p "$INSTALL_DIR"

# 1) Download Enshrouded Dedicated Server payload (Windows)
/opt/depotdownloader/DepotDownloader \
  -app 2278520 \
  -depot 2278521 \
  -os windows \
  -osarch 64 \
  -dir "$INSTALL_DIR" \
  -validate

# 2) Ensure Steamworks runtime DLLs exist (best-effort)
need_dlls=(steamclient64.dll tier0_s64.dll vstdlib_s64.dll)
missing=0
for f in "${need_dlls[@]}"; do
  [[ -f "$INSTALL_DIR/$f" ]] || missing=1
done

if [[ "$missing" -eq 1 ]]; then
  echo "Missing Steam runtime DLLs. Trying Steamworks SDK Redist (App 1007)..."
  TMP_REDIS=/tmp/steam-redist
  mkdir -p "$TMP_REDIS"
  /opt/depotdownloader/DepotDownloader \
    -app 1007 \
    -os windows \
    -osarch 64 \
    -dir "$TMP_REDIS" \
    -validate || true

  for f in "${need_dlls[@]}"; do
    if [[ ! -f "$INSTALL_DIR/$f" ]]; then
      src="$(find "$TMP_REDIS" -type f -name "$f" | head -n1 || true)"
      if [[ -n "$src" ]]; then
        cp -f "$src" "$INSTALL_DIR/$f"
        echo "Copied $f from Steamworks redist"
      fi
    fi
  done
fi

EXE="$(find "$INSTALL_DIR" -maxdepth 4 -type f -name enshrouded_server.exe -print -quit || true)"
if [[ -z "$EXE" ]]; then
  echo "ERROR: enshrouded_server.exe not found after download"
  exit 1
fi

echo "OK: $EXE"
ls -lah "$INSTALL_DIR"/enshrouded_server.exe "$INSTALL_DIR"/steam_api64.dll 2>/dev/null || true
ls -lah "$INSTALL_DIR"/steamclient64.dll "$INSTALL_DIR"/tier0_s64.dll "$INSTALL_DIR"/vstdlib_s64.dll 2>/dev/null || true
