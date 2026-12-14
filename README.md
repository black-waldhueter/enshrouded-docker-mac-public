# Enshrouded Dedicated Server for Apple Silicon Macs

A community Docker setup to run the **Windows Enshrouded Dedicated Server** on Apple Silicon (M1/M2/M3/M4) via Wine.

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
- `docker-compose.image.yml` → prebuilt-image variant (no local build)
- `scripts/start.sh` → runtime bootstrap, Steamworks prep, optional `.env` overrides
- `scripts/update.sh` → payload update + Steam runtime DLL checks
- `scripts/update_check.sh` → daily update check (restart only if payload changed)
- `scripts/backup.sh` → persistent-data backup (retention `KEEP_MAX`, default 5)
- `scripts/healthcheck.sh` → container + Steam-connect health signals
- `install_schedules.sh` / `uninstall_schedules.sh` → install/remove launchd schedules
- `checkpoint.sh` → git tag + source snapshot (see CHECKPOINTS.md)
- `publish_clean.sh` / `cleanup_project.sh` → publishing helpers
- `launchd/` → macOS launchd plists (backup every 2 h via `StartInterval 7200`, update check daily 03:00)
- `.github/workflows/dockerhub.yml` → Docker Hub image build & push
- `run.sh` → operational helper commands
- `CHECKPOINTS.md`, `DOCKERHUB.md`, `MAINTENANCE.md`, `RESET_EVERYTHING.md` → background docs
- `logs/` → host-side command + launchd logs (git-ignored)
- `data/server/enshrouded_container_runtime.log` → runtime stdout/stderr capture (also visible via `./run.sh logs`)

---

## Quick Start (build locally)

```bash
cp .env.example .env
# Optional: edit .env to set server name/slots/password overrides
./run.sh update
./run.sh build
./run.sh up
./run.sh logs
```

## Configure server name / slots / passwords via .env

The `./data/server/enshrouded_server.json` is **not committed** in this repo — it is provisioned by the official server payload when you run `./run.sh update`.

At container start, `scripts/start.sh` will **optionally overwrite** selected fields in that JSON from environment variables (only when the value is non-empty).

1) Copy + edit your `.env`:

```bash
cp .env.example .env
nano .env
```

2) Set any of these (leave empty to keep whatever is in `enshrouded_server.json`):

- `ENSHROUDED_SERVER_NAME`
- `ENSHROUDED_SERVER_SLOTS`
- `ENSHROUDED_SERVER_NAME`, `ENSHROUDED_SERVER_SLOTS` → overrides fields in `data/server/enshrouded_server.json` at startup
- `ENSHROUDED_PORT_QUERY` / `ENSHROUDED_PORT_GAME` → UDP port mapping in `docker-compose.yml` (not server.json fields; `ENSHROUDED_PORT_QUERY` is also used as fallback for `ENSHROUDED_QUERY_PORT` inside server.json)
- `ENSHROUDED_PASSWORD_ADMIN`
- `ENSHROUDED_PASSWORD_FRIEND`
- `ENSHROUDED_PASSWORD_GUEST`
- `ENSHROUDED_PASSWORD_VISITOR`

3) Restart:

```bash
./run.sh down
./run.sh up
./run.sh logs
```

### Optional: enshrouded.env (same directory as enshrouded_server.exe)

If you prefer, you can also create `./data/server/enshrouded.env`. The container will read it and only apply variables that are not already set via Docker/Compose.

## Quick Start (use prebuilt Docker Hub images)

Once images are published, you can use the prebuilt image compose file:

```bash
cp .env.example .env
mkdir -p data/server data/persistentdata data/compatdata data/steamclient

docker compose -f docker-compose.image.yml --profile manual run --rm enshrouded-update
docker compose -f docker-compose.image.yml up -d
docker compose -f docker-compose.image.yml logs -f --tail=200 enshrouded
```

Docker Hub images (published via the `dockerhub.yml` workflow once credentials are configured):
- `black-waldhueter/enshrouded-dedicated-mac-server:latest`
- `black-waldhueter/dedicated-mac-updater:latest`

---

## Commands

```bash
./run.sh update         # Download/update server files
./run.sh update-check   # Daily update check helper (restart only if needed)
./run.sh backup         # Backup persistent data (keeps max 5)
./run.sh healthcheck    # Basic health signals + recent logs
./run.sh schedules      # Install launchd schedules (03:00 update-check, 2h backups)
./run.sh unschedules    # Remove launchd schedules

./run.sh build          # Build runtime image
./run.sh up             # Start container
./run.sh logs           # Follow runtime logs
./run.sh status         # Show service/container state
./run.sh clean          # Remove one-shot leftover containers
./run.sh down           # Stop stack
./run.sh all            # update + build + up + logs
```

---

## Ports

Exposed by default:

- UDP `15637`
- UDP `15638`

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
- `./logs/runtime.log` (captured `./run.sh logs` output)
- `./logs/launchd-backup.log`, `./logs/launchd-updatecheck.log` (schedule output)
- `./data/server/enshrouded_container_runtime.log`

---

## Publishing notes (GitHub / Docker Hub)

Recommended:
- Keep this repo source-only (no game binaries).
- Publish image build instructions, not bundled proprietary payloads.
- Mention platform expectation clearly: Apple Silicon + Docker Desktop.

---

## Acknowledgements

This project does not invent its building blocks — it stands on the shoulders of these tools and projects:

| Component | Role | Link |
|---|---|---|
| **Enshrouded Dedicated Server** | the game & server payload (Windows build run via Wine) | https://enshrouded.com · [Keen Games](https://www.keenhq.com/) |
| **Steam / Steamworks** | Steam client runtime (`steamclient64.dll`, `tier0_s64.dll`, `vstdlib_s64.dll`, `steam_api64.dll`) required by the server | https://store.steampowered.com |
| **DepotDownloader (SteamRE)** | downloads/updates the dedicated-server payload from Steam without a full client | https://github.com/SteamRE/DepotDownloader |
| **Wine** | runs the Windows server binary headless | https://www.winehq.org |
| **Xvfb / X.Org** | virtual display for the headless Wine process | https://www.x.org/ |
| **Debian** | base image for both containers (`debian:bookworm-slim`) | https://www.debian.org |
| **Docker Desktop + Rosetta** | x86/amd64 emulation layer on Apple Silicon | https://www.docker.com → [Rosetta docs](https://docs.docker.com/desktop/apple-silicon/) |

No proprietary game binaries are distributed in this repository — the payload is fetched via DepotDownloader with your own Steam entitlements.

### Development notes

This project was developed with a mix of manual engineering and **AI-assisted implementation/debugging**.

If you fork it, please keep this note (or an equivalent attribution) so users understand the development process and validation context.
