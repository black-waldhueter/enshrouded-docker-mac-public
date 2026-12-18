# Enshrouded Dedicated Server for Apple Silicon (Wine64, single container)

A community Docker setup to run the **Windows Enshrouded Dedicated Server** on Apple Silicon (M1–M4) — one container with Wine + Xvfb + DepotDownloader, steered by a small framework (`run.sh` + `game.conf`).

This is the same setup that runs our live server: the framework drives **hourly update checks (check-first — restart only when the Steam manifest changed)**, a **daily 04:30 restart**, and **daily 05:30 backups with automatic cleanup** of old archives.

---

## Important Disclaimer

- This project does **not** include or redistribute proprietary game binaries.
- You must own the relevant Steam content and comply with Valve/Keen terms.
- This is a community setup and comes **without warranty**.

---

## How it works

- `Dockerfile` builds a single `linux/amd64` image (Debian + .NET 8 + DepotDownloader + Wine + Xvfb + `scripts/start.sh` + the server config template + branding).
- At container start, `scripts/start.sh` pulls the **Windows** depot (`-os windows -osarch 64`) directly into `./data/server-files` via DepotDownloader (`-validate`), seeds `enshrouded_server.json` from `scripts/enshrouded_server.template.json`, applies overrides from `.env`, fixes the Wine prefix + Steam registry, then starts `enshrouded_server.exe` via Wine.
- `game.conf` is the game profile (id, name, schedule times, required env keys). `.env` is the container config (container/image name, ports, memory, `SAVES_DIR`, server overrides).
- `run.sh` is the only operating interface: build/up/down, logs, update flow, backups + restore, and the macOS launchd automation.
- Update checks run **hourly** (`UPDATE_CHECK_HOURS=1`) and are check-first: a manifest probe compares the current Steam depot against `.last-known-manifest`; the server **restarts only if the manifest changed**.
- Backups keep the newest N archives per archive family (`BACKUP_KEEP`, default 10) and clean up older ones; pre-update and pre-restart snapshots are cleaned up the same way.

---

## Requirements

- macOS on Apple Silicon (Mac mini / MacBook / Mac Studio)
- Docker Desktop
- In Docker Desktop, enable **Use Rosetta for x86/amd64 emulation on Apple Silicon**
- Project folder outside `~/Documents` (e.g. `/Users/Shared/Docker/…`) — `~/Documents` is TCC-protected and launchd + Docker will fight it

## Quick start

**Beginner walkthrough — every click explained**: **[QUICKSTART.md](QUICKSTART.md)** — from a plain Mac to a running server and the full recommended setup, no prior knowledge needed.

```bash
cp .env.example .env      # edit: name, ports (defaults 15636/15637), SAVES_DIR, passwords
./run.sh setup            # validate env + SAVES_DIR wizard
./run.sh schedule         # install launchd agents (backup / restart / hourly update check)
./run.sh build
./run.sh up
./run.sh logs
```

The first `up` downloads the full Windows server payload (~2 GB) into `./data/server-files`.

## Ports (UDP)

Compose default matches the running setup:

- `15637/udp` — query port (server browser)
- `15636/udp` — game port

Both are configurable via `GAME_PORT` / `GAME_PORT_GAME` in `.env`. Note: these map **host:container** — keep them in sync with the server ports in `data/server-files/enshrouded_server.json` (`ENSHROUDED_QUERY_PORT`/`ENSHROUDED_GAME_PORT`, template defaults 15637/15636). Changing the host map alone makes the server unreachable.

## Automation (macOS LaunchAgents, gui domain, no sudo)

Installed by `./run.sh schedule` (and re-runnable):

| Job | Label | Schedule | Behaviour |
|---|---|---|---|
| Backup | `com.waldhueter.enshrouded.backup` | daily 05:30 (`BACKUP_HOUR/MINUTE` in `game.conf`) | saves-checkpoint into `backups/`, removes the oldest beyond the retention limit |
| Restart | `com.waldhueter.enshrouded.restart` | daily 04:30 | pre-restart snapshot → stop → start (memory hygiene) |
| Update check | `com.waldhueter.enshrouded.update` | hourly (`UPDATE_CHECK_HOURS` in `.env`) | manifest probe; restart only on a real manifest change |

Status and logs: `./run.sh schedule-status` · job logs land in `./logs/` (`com.waldhueter.enshrouded.*.log`).

## Commands (`run.sh`)

```bash
./run.sh setup           # validate, build, install launchd agents
./run.sh build|up|down   # container lifecycle (up|start, down|stop)
./run.sh restart         # manual restart
./run.sh daily-restart   # the 04:30 job (backup → stop → start)
./run.sh update          # check + pull payload, restart only if changed
./run.sh check-update    # manifest probe only (no restart)
./run.sh logs|status     # runtime output / service state
./run.sh checkpoint|backup      # manual saves snapshot
./run.sh backups|list-backups   # what the retention keeps right now
./run.sh restore <file>  # restore a backup archive
./run.sh schedule-status|schedule-run   # launchd status / kick a job now
./run.sh uninstall|remove       # agents + container stop
./run.sh purge-saves|purge      # destructive: wipes server-files/saves
./run.sh test            # sanity checks
```

## Data and persistence

- `./data/server-files` → game binaries + config (payload from DepotDownloader)
- `${SAVES_DIR}` / `./data/saves` → world saves (put this on a synced or backed-up path)
- named volumes `wineprefix_data`, `steamclient_data` → Wine prefix + Steam client files (deliberately **named** volumes: bind-mounted Wine dirs change ownership on restart and wineserver refuses to run)

## Server config

`data/server-files/enshrouded_server.json` is seeded once from `scripts/enshrouded_server.template.json` (not committed — no defaults leaked). Non-empty `.env` values override name, slots, ports, and group passwords at every start.

## Docker Hub

The workflow `.github/workflows/dockerhub.yml` builds and pushes the single runtime image on `v*` tags or manual dispatch:

- `black-waldhueter/enshrouded-dedicated-mac-server:<tag>`
- `black-waldhueter/enshrouded-dedicated-mac-server:latest`

Requires repo secrets `DOCKERHUB_USERNAME` + `DOCKERHUB_TOKEN`. Background details: `DOCKERHUB.md`.

## Repository layout

- `run.sh` → framework + operating interface (all commands above)
- `game.conf` → game profile (id, times, required env, launchd labels)
- `Dockerfile` → single image: Debian + .NET 8 + DepotDownloader + Wine + Xvfb
- `docker-compose.yml` → service, volumes (saves bind + named wine volumes), UDP ports
- `scripts/start.sh` → container entrypoint (depot pull → config seed/overrides → Wine launch)
- `scripts/enshrouded_server.template.json` → config seed (neutral placeholders only)
- `branding` → startup banner
- `checkpoint.sh`, `publish_clean.sh`, `cleanup_project.sh` → maintenance helpers
- `CHECKPOINTS.md`, `DOCKERHUB.md`, `MAINTENANCE.md`, `RESET_EVERYTHING.md` → background docs
- `logs/`, `data/`, `backups/` → runtime (git-ignored)

## Troubleshooting

### Wine dies at prefix init under QEMU emulation
The compose file sets `WINEESYNC=0`, `WINEFSYNC=0`, `WINE_DISABLE_WRITE_WATCH=1` — these stabilisators are proven; without them the prefix init dies under qemu emulation.

### Steamworks init errors
The payload must contain `steamclient64.dll`, `tier0_s64.dll`, `vstdlib_s64.dll`, `steam_api64.dll` in `./data/server-files` (the updater keeps them aligned after every depot pull).

### No useful runtime output
`./run.sh logs` and `./data/server-files/enshrouded_container_runtime.log` (the launchd job transcripts live in `./logs/`).

### wineserver "not owned by you" after restart
Keep the wine dirs as **named volumes** as shipped; do not convert them to bind mounts.

---

## Acknowledgements

This project does not invent its building blocks — it stands on the shoulders of these tools and projects:

| Component | Role | Link |
|---|---|---|
| **Enshrouded Dedicated Server** | the game & server payload (Windows build run via Wine) | https://enshrouded.com · [Keen Games](https://www.keenhq.com/) |
| **Steam / Steamworks** | Steam client runtime needed by the server | https://store.steampowered.com |
| **DepotDownloader (SteamRE)** | downloads/updates the dedicated-server payload from Steam without a full client | https://github.com/SteamRE/DepotDownloader |
| **Wine** | runs the Windows server binary headless | https://www.winehq.org |
| **Xvfb / X.Org** | virtual display for the headless Wine process | https://www.x.org/ |
| **Debian** | base image for the container (`debian:bookworm-slim`) | https://www.debian.org |
| **Docker Desktop + Rosetta** | x86/amd64 emulation layer on Apple Silicon | https://www.docker.com → [Rosetta docs](https://docs.docker.com/desktop/apple-silicon/) |

No proprietary game binaries are distributed in this repository — the payload is fetched via DepotDownloader with your own Steam entitlements.

### Development notes

This project was developed with a mix of manual engineering and **AI-assisted implementation/debugging**.

If you fork it, please keep this note (or an equivalent attribution) so users understand the development process and validation context.
