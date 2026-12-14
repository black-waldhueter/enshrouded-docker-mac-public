#!/usr/bin/env bash
set -euo pipefail

cd /mnt/enshrouded/server
APPID="${ENSHROUDED_APPID:-2278520}"
RUNTIME_LOG="/mnt/enshrouded/server/enshrouded_container_runtime.log"

# Optional local overrides file (NOT required when using docker-compose .env)
# If present, this will only fill variables that are not already set.
# File location: ./enshrouded.env (next to enshrouded_server.exe)
load_env_file_if_present() {
  local env_file="$1"
  [[ -f "$env_file" ]] || return 0

  echo "Loading optional env overrides from: $env_file"

  while IFS= read -r line || [[ -n "$line" ]]; do
    # strip comments + whitespace
    line="${line%%#*}"
    line="${line%$'\r'}"
    [[ -z "$line" ]] && continue

    # KEY=VALUE (no spaces) — simple parser
    if [[ "$line" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; then
      local key="${line%%=*}"
      local val="${line#*=}"

      # remove surrounding quotes if present
      if [[ "$val" =~ ^\".*\"$ ]]; then val="${val:1:${#val}-2}"; fi
      if [[ "$val" =~ ^\'.*\'$ ]]; then val="${val:1:${#val}-2}"; fi

      if [[ -z "${!key:-}" ]]; then
        export "$key=$val"
      fi
    fi
  done < "$env_file"
}

apply_env_overrides_to_server_json() {
  local json_path="$1"
  [[ -f "$json_path" ]] || return 0

  local tmp
  tmp="$(mktemp)"

  # Only override when the env var is present/non-empty.
  # Supported:
  # - ENSHROUDED_SERVER_NAME
  # - ENSHROUDED_SERVER_SLOTS
  # - ENSHROUDED_QUERY_PORT
  # - ENSHROUDED_PASSWORD_ADMIN / _FRIEND / _GUEST / _VISITOR
  jq \
    --arg name "${ENSHROUDED_SERVER_NAME:-}" \
    --arg slots "${ENSHROUDED_SERVER_SLOTS:-}" \
    --arg qport "${ENSHROUDED_QUERY_PORT:-}" \
    --arg pw_admin "${ENSHROUDED_PASSWORD_ADMIN:-}" \
    --arg pw_friend "${ENSHROUDED_PASSWORD_FRIEND:-}" \
    --arg pw_guest "${ENSHROUDED_PASSWORD_GUEST:-}" \
    --arg pw_visitor "${ENSHROUDED_PASSWORD_VISITOR:-}" \
    '
      (if ($name|length) > 0 then .name = $name else . end)
      | (if ($slots|length) > 0 then .slotCount = ($slots|tonumber) else . end)
      | (if ($qport|length) > 0 then .queryPort = ($qport|tonumber) else . end)
      | (if ($pw_admin|length) > 0 then .userGroups |= (map(if .name == "Admin" then .password = $pw_admin else . end)) else . end)
      | (if ($pw_friend|length) > 0 then .userGroups |= (map(if .name == "Friend" then .password = $pw_friend else . end)) else . end)
      | (if ($pw_guest|length) > 0 then .userGroups |= (map(if .name == "Guest" then .password = $pw_guest else . end)) else . end)
      | (if ($pw_visitor|length) > 0 then .userGroups |= (map(if .name == "Visitor" then .password = $pw_visitor else . end)) else . end)
    ' \
    "$json_path" > "$tmp"

  # Only replace if jq produced a valid file
  if jq -e . >/dev/null 2>&1 < "$tmp"; then
    mv -f "$tmp" "$json_path"
    echo "Applied env overrides to $(basename "$json_path")"
  else
    echo "WARN: jq output invalid; keeping original server json"
    rm -f "$tmp" || true
  fi
}

load_env_file_if_present "./enshrouded.env"

# Convenience: if user changed exposed ports, use query port as default override.
# This keeps docker-compose port mapping and enshrouded_server.json consistent without forcing overrides.
if [[ -z "${ENSHROUDED_QUERY_PORT:-}" && -n "${ENSHROUDED_PORT_QUERY:-}" ]]; then
  export ENSHROUDED_QUERY_PORT="$ENSHROUDED_PORT_QUERY"
fi

apply_env_overrides_to_server_json "./enshrouded_server.json"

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
