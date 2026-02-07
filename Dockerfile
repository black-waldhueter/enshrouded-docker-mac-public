FROM --platform=linux/amd64 debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
    ca-certificates curl unzip bash procps file jq \
    wine xvfb xauth cabextract \
 && rm -rf /var/lib/apt/lists/*

RUN useradd -m -u 1000 -s /bin/bash steam \
 && mkdir -p /opt/bin /mnt/enshrouded/server /mnt/enshrouded/persistentdata \
 && chown -R steam:steam /opt/bin /mnt/enshrouded

COPY scripts/start.sh /opt/bin/start.sh
RUN chmod +x /opt/bin/start.sh

USER steam
WORKDIR /mnt/enshrouded/server
ENTRYPOINT ["/opt/bin/start.sh"]
