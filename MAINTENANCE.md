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
- Retention: newest `KEEP_MAX` archives are kept (default 5), **older archives are removed automatically**
- Manual listing / restore: `./run.sh backups|list-backups`, `./run.sh restore <file>`
- Job: LaunchAgent `com.waldhueter.enshrouded.backup`, log: `./logs/com.waldhueter.enshrouded.backup.out.log`

## Daily restart — 04:30

- Time: `game.conf` → `BACKUP_RESTART` block (`RESTART_ENABLED=true`; time handled by the restart agent)
- Behaviour: pre-restart snapshot → stop → start (memory hygiene, independent of updates)
- Pre-restart snapshots (`pre-restart-*`) are cleaned up on the next run
- Job: LaunchAgent `com.waldhueter.enshrouded.restart`, log: `./logs/com.waldhueter.enshrouded.restart.out.log`

## Schedule administration

```bash
./run.sh schedule-status        # what is installed + next run + recent log lines
./run.sh schedule-run update    # kick a job manually now
./run.sh setup                  # (re)install all agents
./run.sh uninstall              # remove agents + stop container
```

The agents run in the user's launchd gui domain — **no sudo anywhere**. Keep the project folder outside `~/Documents` (TCC), e.g. `/Users/Shared/Docker/`.
