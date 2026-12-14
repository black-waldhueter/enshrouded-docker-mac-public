# Docker Hub publishing

This repo publishes **one image** to Docker Hub using GitHub Actions.

## Image

- `black-waldhueter/enshrouded-dedicated-mac-server:<tag>`
- `black-waldhueter/enshrouded-dedicated-mac-server:latest`

Single `linux/amd64` image: Debian + .NET 8 + DepotDownloader + Wine + Xvfb. (There is no separate updater image anymore — the runtime image does the manifest probe and depot updates.)

## GitHub repo settings

Add secrets:

- `DOCKERHUB_USERNAME` (Docker Hub username)
- `DOCKERHUB_TOKEN` (Docker Hub access token)

## How to publish

Publishing is triggered by pushing a tag that starts with `v`:

```bash
git tag v1.0.0
git push origin v1.0.0
```

Or run the workflow manually from GitHub Actions (workflow_dispatch).

## Using the (prebuilt) image without building locally

Set `IMAGE_NAME` in `.env` to the Hub image and skip the build:

```bash
cp .env.example .env                  # IMAGE_NAME=black-waldhueter/enshrouded-dedicated-mac-server:latest
docker compose pull gameserver        # fetch the prebuilt image
./run.sh up                           # start.sh pulls the payload on first start
```
