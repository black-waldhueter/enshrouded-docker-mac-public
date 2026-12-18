# Getting started — your own Enshrouded server, step by step for beginners

This guide takes you from "I have nothing installed" to "I am playing on my own server" —
even if you have never used the Terminal before. Follow the steps top to bottom; everything
you paste is complete.

**You will need:** a Mac with an M1/M2/M3/M4 chip, internet, about 20 minutes
(the first start downloads the game server). To play, every player needs the game
**Enshrouded** on their computer.

**What you are building, in plain words:** a small program on this Mac (Docker) runs the
official Enshrouded server inside a sealed container (Windows server code + Wine
translation layer). Once started, it updates itself, saves your world automatically, and
restarts itself every night to stay fresh.

**Part 1 of this guide (Steps 1–6) gets you playing. Part 2 turns that into the
recommended long-term setup** — settings, synced worlds, verification, and the jobs
that run by themselves.

---

# Part 1 — From zero to playing

## Before you start — 3 things to check

**1. Do you have Docker Desktop?**
Top-right of your screen (menu bar): a blue **whale icon** means Docker is running — skip to *Step 3*.

**2. Are you on an Apple Silicon Mac?**
Apple logo → "About This Mac" → "Chip" should read **Apple M1/M2/M3/M4**.

**3. Ports to remember (no changes needed):**
`15637/udp` is the join/game port, `15636/udp` is the query port. Both are set up
for you — you only need these numbers later, when friends connect.

## Step 1 — Install Docker Desktop (5 minutes)

**Only if you have no whale icon in the menu bar yet.**

1. Go to **https://www.docker.com/products/docker-desktop/** and choose
   **"Download for Mac — Apple Silicon"**.
2. Open the downloaded `Docker.dmg` and **drag the whale onto Applications**.
3. Start **Docker**. Accept dialogs; type your Mac password if asked
   (typing is invisible — normal).
4. Wait for the whale in the menu bar.

**The important setting — don't skip:**
5. Right-click the whale → **Settings → General** → tick
   **"Use Rosetta for x86/amd64 emulation on Apple Silicon"** → **Apply & restart**.

> Why: the server runs Windows-style code from a Linux box; Rosetta lets your
> Silicon Mac translate it. Without this switch the server cannot start.

## Step 2 — Open the Terminal

**What is the Terminal?** A window where you give the Mac direct text commands.
You paste, you mostly don't type.

1. **⌘ + Space**, type `Terminal`, **Enter**.
2. The window shows a line ending in `$` or `%`.

**How to paste a command box:** copy the grey box from this guide, click into the
Terminal, paste with **⌘ + V**, press **Enter**. Wait before the next box.

## Step 3 — Download the server project (1 minute)

Copy this whole box, paste, **Enter**:

```bash
sudo mkdir -p /Users/Shared/Docker && sudo chown $(whoami) /Users/Shared/Docker
cd /Users/Shared/Docker
git clone https://github.com/black-waldhueter/enshrouded-docker-mac-public.git
cd enshrouded-docker-mac-public
cp .env.example .env
```

**What you will see:**
- `Password:` after the first line — type your Mac password (invisible, then Enter).
- Clone output ending with `Receiving objects: 100%`.

**Check it worked:** type `ls` + Enter — you should see
`Dockerfile`, `docker-compose.yml`, `run.sh`, `.env`. Continue below.

## Step 4 — Name your server and set passwords (2 minutes)

```bash
nano .env
```

The screen becomes a simple text editor (navy bar at the bottom). Move with **arrow keys**.

Find and fill:

```
ENSHROUDED_SERVER_NAME=My Enshrouded Realm
ENSHROUDED_PASSWORD_ADMIN=your-admin-password
ENSHROUDED_PASSWORD_FRIEND=your-player-password
```

- **FRIEND** password = what your players type when they join.
- **ADMIN** password = yours, for the in-game admin commands.
- Everything else stays as-is (empty = sensible defaults, Part 2 fills the favourites).

**Save:** **Ctrl + O**, **Enter**. **Leave:** **Ctrl + X**.

## Step 5 — Start your server

Copy this box, paste, **Enter**:

```bash
./run.sh schedule     # installs automatic updates/backups/restart helpers
./run.sh build        # builds the container (2–5 minutes)
./run.sh up           # downloads the game server and boots it
```

**What you will see:** lots of technical text (ignore it) — then in
`./run.sh logs` the proof your server is up and waiting for players:

```
LogNet: Name:GameNetDriver ... IpNetDriver listening on port 15637
[INFO] Hosting game resuming...
```

Leave the log view with **Ctrl + C** — the server keeps running.

> The first start downloads the game server (~2 GB). Take a break while it fills.

## Step 6 — Play

**On this same Mac:** Enshrouded → main menu → **Join → Connect via IP** →
enter `localhost:15637` (+ your FRIEND password).

**With friends (same WLAN):**
In a second Terminal window:

```bash
ipconfig getifaddr en0
```

A short address like `192.168.178.20` appears. Friends open Enshrouded →
**Join → Connect via IP** → `192.168.178.20:15637` (+ FRIEND password).

**With friends (outside your WLAN):**
Needs your public internet address plus two small router settings
("port forwarding", UDP 15636 + 15637 to this Mac). Every router menu looks
different — search for "Portfreigabe" + your router brand, then friends use
your public IP + `:15637`.

---

# Part 2 — Recommended setup (what we run in production)

## Step 7 — Move the world to a synced folder

Out of the box the world saves into the project folder (`data/saves`). Recommended:
a folder your Mac syncs (iCloud/backup tool):

```bash
./run.sh setup
```

- `[1]` default `~/Documents/Docker/Dedicated Server/Enshrouded_<name>` — iCloud-synced.
- `[2]` custom path — e.g. your synced iCloud Documents area (quote it if it has spaces).
- `[3]` project-internal — no sync.

Then `./run.sh down && ./run.sh up` once to run the server from the new location.

> Don't put the project folder itself into `~/Documents` (macOS protects it — the
> scheduled jobs would fail). Worlds in Documents are fine and get the iCloud bonus.

## Step 8 — The settings card, full version

Edit `.env` (`nano .env`) — the full recommended card:

| Key | Recommended | In plain words |
|---|---|---|
| `ENSHROUDED_SERVER_NAME` | your realm name | what players see when joining |
| `ENSHROUDED_PASSWORD_FRIEND` | a password | what players type to join |
| `ENSHROUDED_PASSWORD_ADMIN` | a password | your admin group access |
| `SAVES_DIR` | your synced folder (Step 7) | where the worlds live |
| `UPDATE_CHECK_HOURS` | `1` | hourly check-first update |
| `MEMORY_LIMIT=12G` + `MEMORY_RESERVATION=4G` | defaults | both world regions stream |
| `ENSHROUDED_PORT_QUERY`/`ENSHROUDED_PORT_GAME` | leave empty | defaults 15637/15636 |

## Step 9 — Verify your server, like we do

`./run.sh logs` — a healthy boot contains, in order:

```
DepotDownloader OK (… for depot 443032)
LogInit: Engine Version: 5.8.2-…+++exilesenhanced+legacy_fls
LogNet: Name:GameNetDriver … IpNetDriver … listening on port 15637
[INFO] Hosting game resuming...
```

Then the **join test** from another device (Step 6). Full circle.

## Step 10 — Game rules and server options

Two places, two jobs:

**1. Everything in `.env` (Step 8):** server name, FRIEND/ADMIN/GUEST/VISITOR
passwords, slots, ports. Applied at every start.

**2. Game rules** (day cycle, XP, hunger, durability, …) live in the server file
`data/server-files/enshrouded_server.json`, block `"GameSettings"`. Beginners way:

1. Stop the server: `./run.sh down`
2. Double-click `data/server-files/enshrouded_server.json` (open with TextEdit).
3. Find the `"GameSettings"` block and change values — keep quotes and commas.
4. Start again: `./run.sh up`

Alternatively a local `data/server/enshrouded.env` file is applied on start for
variables not already set by Docker/compose.

## What runs automatically now

| Every hour | Nightly 04:30 | Nightly 05:30 |
|---|---|---|
| Checks for game updates. New build → update + restart. No update → nothing. | Server restart to keep things fresh. | World save backup into the project folder. |

## Uninstall (clean, if you ever need it)

```bash
./run.sh down           # stop container
./run.sh unschedules    # remove the automatic jobs
```

Keep `${SAVES_DIR}` — it holds your worlds. The Wine prefix and Steam client live in
Docker **named volumes** (`wineprefix_data`, `steamclient_data`) — deleting them just
forces a fresh prefix next start (safe, only slower).

## If something goes wrong

| What you see | What to do |
|---|---|
| `docker: command not found` | Start Docker Desktop (whale icon). |
| `port is already allocated` | Server probably already up — try joining first. |
| Download is slow | The payload is ~2 GB; wait. |
| Wine/virtualization errors | Check the Rosetta setting from Step 1. |
| Any red text you don't understand | Copy the last 10 lines of `./run.sh logs` into an issue on the project's GitHub page. |

Have fun in Embervale. 🕯️
