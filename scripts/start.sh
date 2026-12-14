#!/bin/bash
# =============================================================================
# Enshrouded Dedicated Server - Wine64-Entrypoint (Apple Silicon via linux/amd64)
# =============================================================================
# Ablauf: DepotDownloader (Windows-Depot, -validate) -> Config-Seed/Overrides ->
# Wine-Prefix + Steam-Registry-Fix -> Server-Start.
# Bewährte Basis: enshrouded-m4-solution/option-a-wine64 + altes start.sh
# (Runtime-Log im Volume!) + RS-Lehren 23.09 (laute Fehler, Manifest-Beweis).
# Dieses Skript ist als Volume gemountet - Änderungen greifen nach 'up' OHNE Rebuild.
# =============================================================================
set -euo pipefail

SERVER_DIR="/mnt/enshrouded/server"
APPID="${STEAM_APPID:-2278520}"
DEPOT_ID="${ENSHROUDED_DEPOT:-2278521}"
DD_DIR="${SERVER_DIR}/.DepotDownloader"
DD_LOG="${DD_DIR}/last-run.log"

cat /branding 2>/dev/null || true
cd "${SERVER_DIR}"

# --- Runtime-Log: alles AUCH in das gemountete Server-Verzeichnis schreiben,
# damit Fehler vom Mac aus lesbar sind (Diagnose ohne docker logs) ---
RUNTIME_LOG="${SERVER_DIR}/enshrouded_container_runtime.log"
rt_log() { echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] $1" | tee -a "${RUNTIME_LOG}"; }

if [ -f "${RUNTIME_LOG}" ] && [ "$(stat -c%s "${RUNTIME_LOG}" 2>/dev/null || echo 0)" -gt 52428800 ]; then
    mv -f "${RUNTIME_LOG}" "${RUNTIME_LOG}.old" 2>/dev/null || true
fi

mkdir -p "${DD_DIR}" "${SERVER_DIR}/logs"

# --- Spiel-Update beim Start (UPDATE_ON_START) ---
if [ "${UPDATE_ON_START:-true}" = "true" ]; then
    rt_log "DepotDownloader: App ${APPID} / Depot ${DEPOT_ID} (windows/x64, -validate)..."
    DD_EXIT=0
    /depotdownloader/DepotDownloader \
        -app "${APPID}" \
        -depot "${DEPOT_ID}" \
        -os windows \
        -osarch 64 \
        -dir "${SERVER_DIR}" \
        -validate > "${DD_LOG}" 2>&1 || DD_EXIT=$?

    tail -n 3 "${DD_LOG}" 2>/dev/null || true
    if [ "${DD_EXIT}" -ne 0 ]; then
        rt_log "FEHLER: DepotDownloader Exit ${DD_EXIT} - Details: .DepotDownloader/last-run.log"
    else
        M="$(grep -m1 'Already have manifest' "${DD_LOG}" 2>/dev/null || true)"
        rt_log "DepotDownloader OK ${M:+(${M#*Already have manifest })}"
    fi
else
    rt_log "UPDATE_ON_START=false - Depot-Check übersprungen."
fi

# --- Beweis vor Start ---
if [ ! -f ./enshrouded_server.exe ]; then
    rt_log "ERROR: enshrouded_server.exe fehlt - Depot-Download fehlgeschlagen."
    exit 1
fi

# --- Server-Config: Seed + Env-Overrides ---
if [ ! -f ./enshrouded_server.json ] && [ -f /opt/game/enshrouded_server.template.json ]; then
    cp /opt/game/enshrouded_server.template.json ./enshrouded_server.json
    rt_log "Server-Config aus Vorlage erzeugt."
fi

if [ -f ./enshrouded_server.json ]; then
    TMP="$(mktemp)"
    jq \
        --arg name "${ENSHROUDED_SERVER_NAME:-}" \
        --arg slots "${ENSHROUDED_SERVER_SLOTS:-}" \
        --arg qport "${ENSHROUDED_QUERY_PORT:-}" \
        --arg gport "${ENSHROUDED_GAME_PORT:-}" \
        --arg saves "${CONTAINER_SAVES_DIR:-/mnt/enshrouded/saves}" \
        --arg pw_admin "${ENSHROUDED_PASSWORD_ADMIN:-}" \
        --arg pw_friend "${ENSHROUDED_PASSWORD_FRIEND:-}" \
        --arg pw_guest "${ENSHROUDED_PASSWORD_GUEST:-}" \
        --arg pw_visitor "${ENSHROUDED_PASSWORD_VISITOR:-}" \
        '
          (if ($name|length) > 0 then .name = $name else . end)
        | (if ($slots|length) > 0 then .slotCount = ($slots|tonumber) else . end)
        | (if ($qport|length) > 0 then .queryPort = ($qport|tonumber) else . end)
        | (if ($gport|length) > 0 then .gamePort = ($gport|tonumber) else . end)
        | .saveDirectory = $saves
        | (if ($pw_admin|length) > 0 then .userGroups |= (map(if .name == "Admin" then .password = $pw_admin else . end)) else . end)
        | (if ($pw_friend|length) > 0 then .userGroups |= (map(if .name == "Friend" then .password = $pw_friend else . end)) else . end)
        | (if ($pw_guest|length) > 0 then .userGroups |= (map(if .name == "Guest" then .password = $pw_guest else . end)) else . end)
        | (if ($pw_visitor|length) > 0 then .userGroups |= (map(if .name == "Visitor" then .password = $pw_visitor else . end)) else . end)
        ' ./enshrouded_server.json > "$TMP"
    if jq -e . >/dev/null 2>&1 < "$TMP"; then
        mv -f "$TMP" ./enshrouded_server.json
        rt_log "Server-Config gesetzt (Saves: ${CONTAINER_SAVES_DIR:-/mnt/enshrouded/saves})."
    else
        rt_log "WARN: jq invalid - behalte bestehende Config."
        rm -f "$TMP"
    fi
fi

# --- Wine-Phase ---
WINE_BIN="wine"
command -v wine64 >/dev/null 2>&1 && WINE_BIN="wine64"

rt_log "Wine-Phase startet (Binary: ${WINE_BIN})"
timeout 60 "${WINE_BIN}" --version 2>&1 | tee -a "${RUNTIME_LOG}" || true
rt_log "Wine --version Exit: $?"

export WINEARCH="${WINEARCH:-win64}"
export WINEPREFIX="${WINEPREFIX:-/home/steam/compatdata/wineprefix}"
mkdir -p "${WINEPREFIX}"

if [ ! -d "${WINEPREFIX}/drive_c" ]; then
    rt_log "Wine-Prefix-Init startet (Timeout 600s)..."
    if ! timeout 600 xvfb-run -a "${WINE_BIN}" cmd /c "echo wine-prefix-init" >> "${RUNTIME_LOG}" 2>&1; then
        rt_log "FEHLER: Wine-Prefix-Init fehlgeschlagen/Timeout - Details oben im Log."
        exit 1
    fi
    rt_log "Wine-Prefix-Init OK"
else
    rt_log "Wine-Prefix vorhanden - Init übersprungen."
fi

# --- Steam-Client-Bootstrap (beweis 23:14: steamcmd.zip enthält NUR steamcmd.exe,
# KEINE DLLs - der Feb-Stack hatte stattdessen steamclient64.dll (23 MB) im
# Server-Ordner und Steamworks loggte beweislich ein (connection_log Feb 12).
# Neues Depot bringt NUR steam_api64/steamwebrtc64 - steamclient64.dll fehlt.
# Priorität: 1) DLL aus Server-Ordner (= beweisener Zustand)  2) steamcmd-Selbstseed
# als Fallback mit klarem Warn) ---
STEAM_WIN_DIR="${WINEPREFIX}/drive_c/Program Files (x86)/Steam"
mkdir -p "${STEAM_WIN_DIR}"

# Server-Depot/Archiv kann steamclient-DLLs mitbringen - die bewiesene Quelle:
for f in steamclient64.dll steamclient.dll steam_api64.dll tier0_s64.dll vstdlib_s64.dll; do
    [ -f "./$f" ] && cp -f "./$f" "${STEAM_WIN_DIR}/" || true
done

if [ ! -f "${STEAM_WIN_DIR}/steamclient64.dll" ]; then
    rt_log "WARN: steamclient64.dll fehlt im wineprefix - versuche steamcmd-Selbstseed (Fallback)..."
    mkdir -p "${WINEPREFIX}/steamcmd-cache"
    if curl -fsSL --max-time 120 "https://steamcdn-a.akamaihd.net/client/installer/steamcmd.zip" \
            -o "${WINEPREFIX}/steamcmd-cache/steamcmd.zip" \
       && unzip -oq "${WINEPREFIX}/steamcmd-cache/steamcmd.zip" -d "${STEAM_WIN_DIR}" \
       && timeout 300 xvfb-run -a "${WINE_BIN}" "${STEAM_WIN_DIR}\\steamcmd.exe" +quit >> "${RUNTIME_LOG}" 2>&1; then
        rt_log "steamcmd-Selbstseed beendet (Dlls in Steam-Ordner: $(ls "${STEAM_WIN_DIR}" | wc -l | tr -d ' '))."
    else
        rt_log "FEHLER: steamcmd-Fallback fehlgeschlagen - steamclient64.dll lieg NICHT im Server-Ordner!"
    fi
else
    rt_log "steamclient64.dll in Wineprefix-Pfad vorhanden ✓"
fi

echo "${APPID}" > ./steam_appid.txt

rt_log "Schreibe Steam-Registry-Keys (Output sichtbar - Beweis!)..."
timeout 120 xvfb-run -a "${WINE_BIN}" reg add "HKCU\\Software\\Valve\\Steam" /v "SteamPath" /t REG_SZ /d "C:\\Program Files (x86)\\Steam" /f 2>&1 | tee -a "${RUNTIME_LOG}" || true
timeout 120 xvfb-run -a "${WINE_BIN}" reg add "HKCU\\Software\\Valve\\Steam" /v "InstallPath" /t REG_SZ /d "C:\\Program Files (x86)\\Steam" /f 2>&1 | tee -a "${RUNTIME_LOG}" || true
timeout 120 xvfb-run -a "${WINE_BIN}" reg add "HKLM\\Software\\WOW6432Node\\Valve\\Steam" /v "InstallPath" /t REG_SZ /d "C:\\Program Files (x86)\\Steam" /f 2>&1 | tee -a "${RUNTIME_LOG}" || true

export SteamAppId="${APPID}"
export SteamGameId="${APPID}"
export STEAM_COMPAT_CLIENT_INSTALL_PATH="${STEAM_COMPAT_CLIENT_INSTALL_PATH:-/home/steam/steamclient}"
mkdir -p "${STEAM_COMPAT_CLIENT_INSTALL_PATH}"

rt_log "Starte enshrouded_server.exe (${WINE_BIN} @ xvfb)..."
set +e
xvfb-run -a "${WINE_BIN}" ./enshrouded_server.exe 2>&1 | tee -a "${RUNTIME_LOG}"
EXIT_CODE=${PIPESTATUS[0]}
set -e
rt_log "Server beendet (Exit ${EXIT_CODE})."
exit "${EXIT_CODE}"