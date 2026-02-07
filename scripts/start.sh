#!/usr/bin/env bash
set -euo pipefail

cd /mnt/enshrouded/server
APPID="${ENSHROUDED_APPID:-2278520}"
RUNTIME_LOG="/mnt/enshrouded/server/enshrouded_container_runtime.log"

if [[ ! -f ./enshrouded_server.exe ]]; then
  echo "ERROR: missing /mnt/enshrouded/server/enshrouded_server.exe"
  echo "Run update first: docker compose --profile manual run --rm enshrouded-update"
  exit 1
fi

WINE_BIN="wine"
if command -v wine64 >/dev/null 2>&1; then
  WINE_BIN="wine64"
fi

echo "Using $WINE_BIN"
"$WINE_BIN" --version || true

export WINEARCH="${WINEARCH:-win64}"
export WINEDEBUG="${WINEDEBUG:--all}"
export WINEPREFIX="${WINEPREFIX:-/home/steam/compatdata/wineprefix}"
export SteamAppId="$APPID"
export SteamGameId="$APPID"
export STEAM_COMPAT_CLIENT_INSTALL_PATH="${STEAM_COMPAT_CLIENT_INSTALL_PATH:-/home/steam/steamclient}"

mkdir -p "$WINEPREFIX" "$STEAM_COMPAT_CLIENT_INSTALL_PATH"

if [[ ! -d "$WINEPREFIX/drive_c" ]]; then
  xvfb-run -a "$WINE_BIN" cmd /c "echo wine-prefix-init"
fi

STEAM_WIN_DIR="$WINEPREFIX/drive_c/Program Files (x86)/Steam"
mkdir -p "$STEAM_WIN_DIR"

echo "$APPID" > ./steam_appid.txt

for f in steamclient64.dll steamclient.dll steam_api64.dll tier0_s64.dll vstdlib_s64.dll; do
  if [[ -f "./$f" ]]; then
    cp -f "./$f" "$STEAM_WIN_DIR/" || true
  fi
done

xvfb-run -a "$WINE_BIN" reg add "HKCU\\Software\\Valve\\Steam" /v "SteamPath" /t REG_SZ /d "C:\\Program Files (x86)\\Steam" /f || true
xvfb-run -a "$WINE_BIN" reg add "HKCU\\Software\\Valve\\Steam" /v "InstallPath" /t REG_SZ /d "C:\\Program Files (x86)\\Steam" /f || true
xvfb-run -a "$WINE_BIN" reg add "HKLM\\Software\\WOW6432Node\\Valve\\Steam" /v "InstallPath" /t REG_SZ /d "C:\\Program Files (x86)\\Steam" /f || true

echo "Starting enshrouded_server.exe"
echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] launch" | tee -a "$RUNTIME_LOG"

set +e
xvfb-run -a "$WINE_BIN" ./enshrouded_server.exe 2>&1 | tee -a "$RUNTIME_LOG"
exit_code=${PIPESTATUS[0]}
set -e

echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] exited with code $exit_code" | tee -a "$RUNTIME_LOG"
exit "$exit_code"
