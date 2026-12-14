#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
TS="$(date '+%Y-%m-%d_%H%M%S')"
NAME="checkpoint-${TS}"
OUTDIR="$ROOT/checkpoints"
mkdir -p "$OUTDIR"

cd "$ROOT"

# Ensure clean commit of current repo state (without data/logs)
if [[ ! -d .git ]]; then
  echo "ERROR: no .git found in $ROOT. Initialize/publish first." >&2
  exit 1
fi

git add -A
if ! git diff --cached --quiet; then
  git commit -m "Checkpoint ${NAME}" || true
fi

# Tag
if git rev-parse "$NAME" >/dev/null 2>&1; then
  echo "Tag already exists: $NAME" >&2
else
  git tag -a "$NAME" -m "${NAME}"
fi

# Create an archive snapshot (project files only, no git metadata)
ARCHIVE="$OUTDIR/${NAME}.tar.gz"
# Use git archive so it contains only tracked files

git archive --format=tar.gz -o "$ARCHIVE" HEAD

echo "Created tag: $NAME"
echo "Created archive: $ARCHIVE"
