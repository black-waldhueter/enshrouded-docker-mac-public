# Maintenance & Automation

This project includes optional automation scripts for low-maintenance hosting.

## Backups (every 2 hours, keep max 5)

- Script: `./scripts/backup.sh`
- Output: `./backups/enshrouded-backup-YYYYMMDD-HHMMSS.tgz`
- Default retention: 5 files (override via `KEEP_MAX`)

Manual run:
```bash
./run.sh backup
```

## Update check (daily at 03:00)

- Script: `./scripts/update_check.sh`
- Strategy:
  - snapshot DepotDownloader manifest hashes
  - run updater
  - if manifests changed: restart server

Manual run:
```bash
./run.sh update-check
```

## Healthcheck

- Script: `./scripts/healthcheck.sh`
- Checks:
  - container running
  - recent logs
  - whether Steam connected message appears in runtime log

Manual run:
```bash
./run.sh healthcheck
```

## Schedules (macOS launchd)

Install:
```bash
./run.sh schedules
```

Uninstall:
```bash
./run.sh unschedules
```

Logs:
- `./logs/launchd-backup.log`
- `./logs/launchd-updatecheck.log`

Files:
- `./launchd/com.black-waldhueter.enshrouded.backup.plist`
- `./launchd/com.black-waldhueter.enshrouded.updatecheck.plist`
