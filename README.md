# Enshrouded Dedicated Server for Apple Silicon Macs

A community Docker setup to run the **Windows Enshrouded Dedicated Server** on Apple Silicon (M1/M2/M3/M4) via Wine.

Project identity proposal: **Black Waldhueter**.

---

## Important Disclaimer

- This project does **not** include or redistribute proprietary game binaries.
- You must own the relevant Steam content and comply with Valve/Keen terms.
- This is a community setup and comes **without warranty**.

---

## Why this project exists

Enshrouded dedicated hosting on Apple Silicon is hard because the server payload is commonly Windows-first. This repo provides a practical, reproducible path using:

- Docker Desktop on macOS
- `linux/amd64` runtime container
- Wine + Xvfb headless execution
- DepotDownloader updater container (`linux/arm64`)
- Persistent volumes + structured logs

---

## Requirements

- macOS on Apple Silicon (Mac mini / MacBook / Mac Studio)
- Docker Desktop
- In Docker Desktop, enable:
  - **Use Rosetta for x86/amd64 emulation on Apple Silicon**

---

## Repository layout

- `Dockerfile` → runtime image (Wine server launcher)
- `Dockerfile.depotdownloader` → update image (download dedicated payload)
- `docker-compose.yml` → services + volumes + ports
- `scripts/start.sh` → runtime bootstrap + Steamworks prep
- `scripts/update.sh` → payload update + Steam runtime DLL checks
- `run.sh` → operational helper commands
- `logs/` → host-side command logs
- `data/server/enshrouded_container_runtime.log` → runtime stdout/stderr capture

---

## Quick Start

```bash
cp .env.example .env
./run.sh update
./run.sh build
./run.sh up
./run.sh logs
```

---

## Commands

```bash
./run.sh update   # Download/update server files
./run.sh build    # Build runtime image
./run.sh up       # Start container
./run.sh logs     # Follow runtime logs
./run.sh status   # Show service/container state
./run.sh clean    # Remove one-shot leftover containers
./run.sh down     # Stop stack
./run.sh all      # update + build + up + logs
```

---

## Ports

Exposed by default:

- UDP `15636`
- UDP `15637`
- TCP `15636`
- TCP `15637`

Adjust in `docker-compose.yml` if needed.

---

## Data and persistence

- `./data/server` → server binaries/config/logs
- `./data/persistentdata` → save/persistent files
- `./data/compatdata` → Wine prefix
- `./data/steamclient` → compatibility steam path

---

## Troubleshooting

### Steamworks init errors
If you see Steam init / client directory errors:

1. Verify `steam_appid.txt` is `2278520`
2. Verify these files exist in `data/server`:
   - `steam_api64.dll`
   - `steamclient64.dll`
   - `tier0_s64.dll`
   - `vstdlib_s64.dll`
3. Re-run:
   ```bash
   ./run.sh update
   ./run.sh up
   ./run.sh logs
   ```

### Emulation crashes on Apple Silicon
- Re-check Docker Desktop Rosetta setting.
- Restart Docker Desktop after changing emulation settings.

### No useful runtime output
Check:
- `./logs/runtime.log`
- `./data/server/enshrouded_container_runtime.log`

---

## Publishing notes (GitHub / Docker Hub)

Recommended:
- Keep this repo source-only (no game binaries).
- Publish image build instructions, not bundled proprietary payloads.
- Mention platform expectation clearly: Apple Silicon + Docker Desktop.

---

## Acknowledgements

This project was developed with a mix of manual engineering and **AI-assisted implementation/debugging**.

If you fork it, please keep this note (or an equivalent attribution) so users understand the development process and validation context.
