# Docker Hub publishing

This repo can publish two images to Docker Hub using GitHub Actions.

## Images

- Runtime (Wine, server launcher):
  - `black-waldhuerter/enshrouded-dedicated-mac-server:<tag>`
  - `black-waldhuerter/enshrouded-dedicated-mac-server:latest`

- Updater (DepotDownloader):
  - `black-waldhuerter/dedicated-mac-updater:<tag>`
  - `black-waldhuerter/dedicated-mac-updater:latest`

## GitHub repo settings

Add secrets:

- `DOCKERHUB_USERNAME` (Docker Hub username)
- `DOCKERHUB_TOKEN` (Docker Hub access token)

## How to publish

Publishing is triggered by pushing a tag that starts with `v`:

```bash
git tag v0.1.0
git push origin v0.1.0
```

Or run the workflow manually from GitHub Actions (workflow_dispatch).

## Using the images

Use `docker-compose.image.yml`:

```bash
cp .env.example .env
mkdir -p data/server data/persistentdata data/compatdata data/steamclient

docker compose -f docker-compose.image.yml --profile manual run --rm enshrouded-update
docker compose -f docker-compose.image.yml up -d
docker compose -f docker-compose.image.yml logs -f --tail=200 enshrouded
```
