# Checkpoints

Use `./checkpoint.sh` to create a checkpoint tag and a source archive.

- Tag format: `checkpoint-YYYY-MM-DD_HHMMSS`
- Archive output: `./checkpoints/<tag>.tar.gz`

Run:

```bash
./checkpoint.sh
```

Notes:
- Uses `git archive`, so runtime data (`data/`, `logs/`, `backups/`) are not included unless tracked.
