# Clean Reset (local + GitHub)

## 0) Delete the wrong GitHub repo (recommended)
Open GitHub in your browser:
- Repo → **Settings** → **Danger Zone** → **Delete this repository**

(We can’t reliably do this automatically without risking mistakes.)

## 1) Clean local git state (two possible folders)
Run:

```bash
bash ./reset_local_git_everywhere.sh
```

This will:
- remove/backup any `.git` folders
- remove `logs/` and `data/` folders (local runtime only)

## 2) Publish ONLY project files
Run:

```bash
bash ./publish_clean.sh
```

It will:
- prompt for your token (hidden input)
- create the repo via GitHub API (if missing)
- commit only the whitelisted project files
- push to GitHub
- remove any token-bearing remote afterwards

After publish: **revoke the token**.
