# Maintenance & Automation

The framework `run.sh` drives the whole automation. Schedule times live in `game.conf`, intervals in `.env`.

## Update check — hourly, check-first

- Source of truth: `.env` → `UPDATE_CHECK_HOURS=1` (default in the live setup: hourly)
- Probe: `./run.sh check-update` — runs DepotDownloader in a throwaway container against the Steam manifest and compares it with `.last-known-manifest`
- Real run: `./run.sh update` — pulls the payload only when the manifest changed, then restarts the container — **the server keeps running otherwise**
- Job: LaunchAgent `com.waldhueter.enshrouded.update` (installed by `./run.sh setup`), log: `./logs/com.waldhueter.enshrouded.update.out.log`

## Backups — daily 05:30 with retention

- Time: `game.conf` → `BACKUP_HOUR=5`, `BACKUP_MINUTE=30`
- Script path: `./run.sh checkpoint` (same operation the agent calls), output `./backups/enshrouded-backup-YYYYMMDD-HHMMSS.tar.gz`
- Retention: newest `BACKUP_KEEP` archives are kept per archive family (default 10), **older archives are removed automatically**. The agent jobs run with the default — a custom value can be set in the launchd agent's `EnvironmentVariables` or as a shell override for manual runs; reading it from `.env` is not implemented.
- Manual listing / restore: `./run.sh backups|list-backups`, `./run.sh restore <file>`
- Job: LaunchAgent `com.waldhueter.enshrouded.backup`, log: `./logs/com.waldhueter.enshrouded.backup.out.log`

## Daily restart — 04:30

- Time: `run.sh` defaults `RESTART_HOUR=4`, `RESTART_MINUTE=30` (active because `RESTART_ENABLED=true` in `game.conf`)
- Behaviour: pre-restart snapshot → stop → start (memory hygiene, independent of updates)
- Pre-restart snapshots (`pre-restart-*`) are cleaned up on the next run
- Job: LaunchAgent `com.waldhueter.enshrouded.restart`, log: `./logs/com.waldhueter.enshrouded.restart.out.log`

## Schedule administration

```bash
./run.sh schedule-status        # what is installed + next run + recent log lines
./run.sh schedule-run update    # kick a job manually now
./run.sh schedule               # (re)install all agents
./run.sh uninstall              # remove agents + stop container
```

The agents run in the user's launchd gui domain — installing and running them needs no sudo (the legacy cleanup for old `/Library/LaunchDaemons` entries in `cmd_schedule` is the only sudo call that can appear). Keep the project folder outside `~/Documents` (TCC), e.g. `/Users/Shared/Docker/`.
