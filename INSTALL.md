# Installation & Recommended Setup (Enshrouded Enhanced, Apple Silicon/Docker Desktop)

A complete first-install walkthrough based on a validated live setup. Estimated time:
15 minutes plus the 2 GB payload download. The absolute-beginner version (every click
explained) lives in **[QUICKSTART.md](QUICKSTART.md)** — this document adds the
recommended setup and the verification points.

---

## 1. Prerequisites

1. **macOS 13+ on Apple Silicon** (M1/M2/M3/M4).
2. **Docker Desktop** running, with **"Use Rosetta for x86/amd64 emulation"** enabled
   (Settings → General) — the container is `linux/amd64`.
3. Players need the game **Enshrouded**; joining Isle of Siptah regions requires the
   **Isle of Siptah DLC** per player.
4. Project folder location: recommended **`/Users/Shared/Docker/`** (TCC-free — keeps
   launchd agents and Docker out of the `~/Documents` sandbox).

```bash
sudo mkdir -p /Users/Shared/Docker && sudo chown $(whoami) /Users/Shared/Docker
cd /Users/Shared/Docker
git clone https://github.com/black-waldhueter/enshrouded-docker-mac-public.git
cd enshrouded-docker-mac-public
```

## 2. Configure `.env` (recommended values)

```bash
cp .env.example .env
nano .env
```

| Key | Recommended | Why |
|---|---|---|
| `ENSHROUDED_SERVER_NAME` | your realm name | browser + join dialog |
| `ENSHROUDED_PASSWORD_FRIEND` | a password | what players type to join |
| `ENSHROUDED_PASSWORD_ADMIN` | a password | your admin group |
| `SAVES_DIR` | a path in your **synced** iCloud Documents (e.g. `"/Users/<you>/Documents/Docker/Dedicated Server/Enshrouded_MyRealm"`) | free off-site backup for the worlds; quote it if it contains spaces |
| `UPDATE_CHECK_HOURS` | `1` | hourly check-first update (restart only when Funcom shipped a build) |
| `MEMORY_LIMIT` / `MEMORY_RESERVATION` | `12G` / `4G` (defaults) | both world regions stream into memory |
| `ENSHROUDED_PORT_QUERY` / `ENSHROUDED_PORT_GAME` | leave empty | defaults 15637/15636 |

`TZ` is read from your system; leave unless you want a fixed zone.

## 3. Choose the saves location

```bash
./run.sh setup
```

- `[1]` default `~/Documents/Docker/Dedicated Server/Enshrouded_<name>` — iCloud-synced.
- `[2]` custom path — recommended if you have a synced area outside the default.
- `[3]` project-internal (`data/saves`) — no sync.

## 4. Install automation & start

```bash
./run.sh schedule    # launchd agents: hourly update check, daily 04:30 restart, daily 05:30 backup
./run.sh build       # linux/amd64 image (2–5 min)
./run.sh up          # downloads the Windows server payload via DepotDownloader (~2 GB)
./run.sh logs
```

## 5. Verify the install

A healthy boot ends with the server hosting the world. In `./run.sh logs` look for:

```
LogNet: Name:GameNetDriver ... IpNetDriver ... listening on port 15637
[INFO] Enshrouded server level seed is ...
[INFO] Hosting game resuming...
```

Join from a nearby machine (in-game → Join → Connect via IP → `<host-ip>:15637`,
FRIEND password). `./run.sh status` shows the container state and stats.

## 6. Game settings

- **Managed by `.env`** (applied at every start): server name, group passwords
  (Admin/Friend/Guest/Visitor), slots, ports.
- **Everything else** (day cycle, XP, hunger, …) lives in
  `data/server-files/enshrouded_server.json` → block `"GameSettings"`.
  Only edit while the server is stopped (`./run.sh down`), then `./run.sh up`.
- Alternative: a local `data/server/enshrouded.env` file — the container applies
  variables that are not already set by Docker/compose.

## 7. What runs automatically

| Job | When | What |
|---|---|---|
| Update check | hourly | depot probe → payload refresh → restart only on manifest change |
| Backup | daily 05:30 | world/save checkpoint into the project's `backups/`, oldest pruned |
| Restart | daily 04:30 | snapshot → stop → start (memory hygiene) |

Check anytime: `./run.sh schedule-status` — job transcripts in `./logs/`.

## 8. Uninstall

```bash
./run.sh down           # stop container
./run.sh unschedules    # remove launchd agents
```

Keep `${SAVES_DIR}` — it holds your worlds. The Wine prefix and Steam client live in
Docker **named volumes** (`wineprefix_data`, `steamclient_data`) — deleting them forces
a fresh prefix on the next start (safe, just slower).

---

## Troubleshooting quick links

- Browser-list / join problems → README *Troubleshooting* (Steam bootstrap is
  Conan-specific — Enshrouded players join via IP or the browser, no FLS step needed)
- Wine prefix errors → verify the Rosetta setting; the shipped Wine stabilisers
  (`WINEESYNC=0`, `WINEFSYNC=0`, `WINE_DISABLE_WRITE_WATCH=1`) are required — they are
  set by the compose file, don't remove them
- `setsockopt`/listen failures → make sure no other service holds 15636/15637
