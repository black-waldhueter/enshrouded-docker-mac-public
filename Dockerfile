# =============================================================================
# Enshrouded Dedicated Server - Wine64-Stack (Apple Silicon, linux/amd64)
# =============================================================================
# Eigenes Spiel-Image (Lektion: Spiele mit Windows-Binary brauchen Wine -
# framework-generisches init.sh flow hier ersetzt durch scripts/start.sh):
#   DepotDownloader (linux-x64, im Image) zieht das WINDOWS-Depot direkt beim
#   Container-Start; danach Wine-Prefix-Init + Steam-Registry-Fix + Start.
# Bewährte Basis: enshrouded-m4-solution/option-a-wine64 (Windows-Depot-Stack-Analyse Feb 2026).

FROM --platform=linux/amd64 debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
    ca-certificates curl unzip bash procps file jq gettext-base \
    wine xvfb xauth cabextract \
 && rm -rf /var/lib/apt/lists/*

# .NET 8 Runtime (DepotDownloader linux-x64)
RUN curl -sL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh \
 && chmod +x /tmp/dotnet-install.sh \
 && /tmp/dotnet-install.sh --channel 8.0 --runtime dotnet --install-dir /usr/share/dotnet \
 && ln -sf /usr/share/dotnet/dotnet /usr/bin/dotnet \
 && rm -f /tmp/dotnet-install.sh

# DepotDownloader (linux/amd64 - läuft unter der amd64-Emulation von Docker Desktop)
ARG DEPOT_DOWNLOADER_VERSION=3.4.0
RUN curl -sL "https://github.com/SteamRE/DepotDownloader/releases/download/DepotDownloader_${DEPOT_DOWNLOADER_VERSION}/DepotDownloader-linux-x64.zip" -o /tmp/dd.zip \
 && mkdir -p /depotdownloader \
 && unzip /tmp/dd.zip -d /depotdownloader \
 && chmod +x /depotdownloader/DepotDownloader \
 && rm -f /tmp/dd.zip

RUN groupadd -g 1000 steam && useradd -u 1000 -g 1000 -m -s /bin/bash steam \
 && mkdir -p /home/steam/server /home/steam/compatdata /home/steam/steamclient /mnt/enshrouded/saves \
 && chown -R steam:steam /home/steam /mnt/enshrouded

COPY --chown=steam:steam scripts/start.sh /opt/bin/start.sh
COPY --chown=steam:steam scripts/enshrouded_server.template.json /opt/game/enshrouded_server.template.json
COPY branding /branding

RUN chmod +x /opt/bin/start.sh

USER steam
WORKDIR /home/steam/server

EXPOSE 15636/udp 15637/udp

# HEALTHCHECK: Wine-Prozess muss sichtbar sein (Start inkl. Depot-Download
# kann dauern - daher 10m Start-Periode)
HEALTHCHECK --start-period=10m --interval=30s --timeout=10s \
    CMD pgrep -f "enshrouded_server" >/dev/null || exit 1

ENTRYPOINT ["/opt/bin/start.sh"]