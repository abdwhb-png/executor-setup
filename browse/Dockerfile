FROM node:24-bookworm-slim@sha256:873f586f3794f52281bd039bf02c048a0be08fde619338f9941bad1eb6b34530

ENV DEBIAN_FRONTEND=noninteractive \
    HOME=/home/browse \
    XDG_CONFIG_HOME=/home/browse/.config \
    XDG_DATA_HOME=/home/browse/.local/share \
    XDG_STATE_HOME=/home/browse/.local/state \
    XDG_CACHE_HOME=/tmp/browse-cache

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl \
 && rm -rf /var/lib/apt/lists/* \
 && npm config set ignore-scripts=true \
 && npm config set min-release-age=7 \
 && npm config set allow-git=none \
 && npm i -g supergateway@4.1.0 \
 && useradd -u 1001 -d /home/browse -s /bin/sh browse \
 && mkdir -p /home/browse/.local/bin /home/browse/.config/browse /home/browse/.local/share/browse /home/browse/.local/state/browse /tmp/browse-cache \
 && curl -fsSL https://opencode.ai/browse/install -o /tmp/browse-install.sh \
 && HOME=/home/browse bash /tmp/browse-install.sh --version 0.1.5 --no-setup \
 && rm -f /tmp/browse-install.sh \
 && chown -R browse:browse /home/browse /tmp/browse-cache

USER browse
WORKDIR /home/browse
ENV PATH=/home/browse/.local/bin:/usr/local/bin:/usr/bin:/bin
