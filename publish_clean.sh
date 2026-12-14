#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
TS="$(date +%Y%m%d-%H%M%S)"
LOGDIR="$ROOT/logs"
mkdir -p "$LOGDIR"
OUT="$LOGDIR/publish-clean-$TS.log"

# Only these files will be published
PUBLISH_PATHS=(
  ".dockerignore"
  ".env.example"
  ".gitignore"
  "Dockerfile"
  "Dockerfile.depotdownloader"
  "LICENSE"
  "README.md"
  "docker-compose.yml"
  "docker-compose.image.yml"
  "cleanup_project.sh"
  "checkpoint.sh"
  "install_schedules.sh"
  "uninstall_schedules.sh"
  "run.sh"
  "CHECKPOINTS.md"
  "DOCKERHUB.md"
  "MAINTENANCE.md"
  "RESET_EVERYTHING.md"
  ".github/workflows/dockerhub.yml"
  "launchd/com.black-waldhueter.enshrouded.backup.plist"
  "launchd/com.black-waldhueter.enshrouded.updatecheck.plist"
  "scripts/start.sh"
  "scripts/update.sh"
  "scripts/update_check.sh"
  "scripts/backup.sh"
  "scripts/healthcheck.sh"
)

# Defaults
DEFAULT_OWNER="black-waldhueter"
DEFAULT_REPO="enshrouded-docker-mac-public"
DEFAULT_BRANCH="main"

{
  echo "=== PUBLISH CLEAN $TS ==="
  echo "ROOT=$ROOT"

  if ! command -v git >/dev/null 2>&1; then
    echo "ERROR: git not found. Install Xcode Command Line Tools first."
    exit 1
  fi

  echo
  read -r -p "GitHub owner [$DEFAULT_OWNER]: " OWNER
  OWNER="${OWNER:-$DEFAULT_OWNER}"

  read -r -p "Repo name [$DEFAULT_REPO]: " REPO
  REPO="${REPO:-$DEFAULT_REPO}"

  read -r -p "Default branch [$DEFAULT_BRANCH]: " BRANCH
  BRANCH="${BRANCH:-$DEFAULT_BRANCH}"

  echo
  echo "Enter GitHub token (input hidden):"
  read -r -s TOKEN
  echo

  if [[ -z "$TOKEN" ]]; then
    echo "ERROR: token empty"
    exit 1
  fi

  FULL_REPO="$OWNER/$REPO"
  echo "Publishing to: https://github.com/$FULL_REPO"

  cd "$ROOT"

  # Sanity: ensure required paths exist
  for p in "${PUBLISH_PATHS[@]}"; do
    if [[ ! -e "$p" ]]; then
      echo "ERROR: missing required path: $p"
      exit 1
    fi
  done

  # Fresh git init (only in this folder)
  if [[ ! -d .git ]]; then
    git init
  fi

  git config user.name "Black Waldhueter" || true
  git config user.email "black-waldhueter@users.noreply.github.com" || true

  git checkout -B "$BRANCH" >/dev/null 2>&1 || git branch -M "$BRANCH"

  # Stage ONLY whitelisted files
  git rm -r --cached . >/dev/null 2>&1 || true
  git add -- "${PUBLISH_PATHS[@]}"

  if ! git diff --cached --quiet; then
    git commit -m "Initial public release: Enshrouded Docker for Apple Silicon" || true
  fi

  # Create repo if missing (GitHub API)
  # If it already exists, API will return 422 – that's okay.
  echo
  echo "Creating repo (best-effort, ok if already exists)..."
  API_OUT="/tmp/gh-create-$TS.json"
  set +e
  http_code=$(curl -m 20 --connect-timeout 7 -sS \
    -o "$API_OUT" -w "%{http_code}" \
    -X POST \
    -H "Accept: application/vnd.github+json" \
    -H "Authorization: Bearer $TOKEN" \
    -H "X-GitHub-Api-Version: 2022-11-28" \
    https://api.github.com/user/repos \
    -d "{\"name\":\"$REPO\",\"private\":false,\"description\":\"Enshrouded Dedicated Server on Apple Silicon (Docker + Wine)\"}")
  curl_rc=$?
  set -e

  if [[ $curl_rc -ne 0 ]]; then
    echo "WARN: GitHub API request failed (curl rc=$curl_rc). Continuing to push anyway..."
  fi
  echo "HTTP $http_code"
  if [[ -f "$API_OUT" ]]; then
    head -c 400 "$API_OUT"; echo
  fi

  if [[ "$http_code" != "201" && "$http_code" != "422" && "$http_code" != "200" && "$http_code" != "" ]]; then
    echo "WARN: unexpected GitHub API status ($http_code). Continuing to push anyway..."
  fi

  # Push using token in URL (do not store it afterwards)
  echo
  echo "Pushing..."
  TOKEN_REMOTE="https://$OWNER:$TOKEN@github.com/$FULL_REPO.git"
  CLEAN_REMOTE="https://github.com/$FULL_REPO.git"

  git remote remove origin >/dev/null 2>&1 || true
  git remote add origin "$TOKEN_REMOTE"

  git push -u origin "$BRANCH"

  # Remove token from stored remote
  git remote set-url origin "$CLEAN_REMOTE"

  echo "=== DONE ==="
  echo "Repo: https://github.com/$FULL_REPO"
  echo "IMPORTANT: revoke the token now."
} 2>&1 | tee "$OUT"

echo "Wrote: $OUT"
