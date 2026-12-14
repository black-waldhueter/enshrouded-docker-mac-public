# Clean Reset (local + GitHub)

## 0) Delete the wrong GitHub repo (recommended)
Open GitHub in your browser:
- Repo → **Settings** → **Danger Zone** → **Delete this repository**

(We can’t reliably do this automatically without risking mistakes.)

## 1) Clean local git state

Runtime data (`data/`, `logs/`) contains savegames and credentials — move them away first if you still need them. Then:

```bash
rm -rf .git
```

Runtime data is never committed (see `.gitignore`), so normally only `.git` needs to go for a fresh publish. Delete `data/`/`logs/` yourself only if you want an empty runtime.

## 2) Publish ONLY project files
Run:

```bash
bash ./publish_clean.sh
```

It will:
- prompt for your token (hidden input)
- create the repo via GitHub API (if missing, using `DEFAULT_REPO` from the script)
- commit only the whitelisted project files
- push to GitHub
- remove any token-bearing remote afterwards

After publish: **revoke the token**.
