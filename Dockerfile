FROM node:24-bookworm-slim@sha256:873f586f3794f52281bd039bf02c048a0be08fde619338f9941bad1eb6b34530 AS build-tools

RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ca-certificates curl \
 && rm -rf /var/lib/apt/lists/*

FROM build-tools AS guarded-npm

ARG TARGETARCH
RUN set -eu; \
    case "$TARGETARCH" in \
      amd64) asset=sfw-free-linux-x86_64; sha256=1f24d2628aeb3995f1f2651509e37641c7c41d07749ac68594ecb5bb2dd44d8a ;; \
      arm64) asset=sfw-free-linux-arm64; sha256=474cdb684e42d33d4b697dedd7d90c159d71380be0e53c496f0e7097c3617a6c ;; \
      *) echo "Unsupported Browse architecture: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    curl -fsSL "https://github.com/SocketDev/sfw-free/releases/download/v1.16.0/$asset" -o /usr/local/bin/sfw; \
    echo "$sha256  /usr/local/bin/sfw" | sha256sum -c -; \
    chmod 755 /usr/local/bin/sfw

FROM guarded-npm AS workspace-dependencies

WORKDIR /opt/mcp
COPY .npmrc package.json package-lock.json ./
COPY browse/package.json browse/
COPY hugeicons/package.json hugeicons/
ARG MCP_WORKSPACE
RUN test -n "$MCP_WORKSPACE" \
 && sfw npm ci --workspace="$MCP_WORKSPACE" --omit=dev --no-audit --no-fund --cache /tmp/npm-cache \
 && rm -rf /tmp/npm-cache

FROM guarded-npm AS browse-binary

# Use the baseline amd64 binary so an image built on an AVX2 host also runs on older CPUs.
ARG BROWSE_VERSION=0.4.0
RUN set -eu; \
    case "$TARGETARCH" in \
      amd64) target=linux-x64-baseline; integrity='dxSZSioIZEIrWPgGBeUz8V0KSukn97gyaroNIpq5xkd0RE/eZe2K1+BxjgRsyhlmebS9HpuIjhATo6VNgb3I8Q==' ;; \
      arm64) target=linux-arm64; integrity='qhbjVTLoEmpHS5K77HuFbQVDJrMuPLjmALlLg16l146KjtHMN6j9GK5nyTKfLSRJm0SaU3VCTxyy1FOZYrkMjw==' ;; \
    esac; \
    sfw npm pack "@opencode/browse-$target@$BROWSE_VERSION" --ignore-scripts --min-release-age=7 --allow-git=none --pack-destination /tmp --cache /tmp/npm-cache; \
    archive="/tmp/opencode-browse-$target-$BROWSE_VERSION.tgz"; \
    actual="$(openssl dgst -sha512 -binary "$archive" | openssl base64 -A)"; \
    test "$actual" = "$integrity" || { echo "Browse tarball checksum mismatch" >&2; exit 1; }; \
    tar -xzf "$archive" -C /tmp package/bin/browse; \
    install -m 755 /tmp/package/bin/browse /usr/local/bin/browse

FROM build-tools AS browse

ENV HOME=/home/browse \
    XDG_CONFIG_HOME=/home/browse/.config \
    XDG_DATA_HOME=/home/browse/.local/share \
    XDG_STATE_HOME=/home/browse/.local/state \
    XDG_CACHE_HOME=/tmp/browse-cache

RUN useradd -u 1001 -d /home/browse -s /bin/sh browse \
 && mkdir -p /home/browse/.config/browse /home/browse/.local/share/browse /home/browse/.local/state/browse /tmp/browse-cache \
 && chown -R browse:browse /home/browse /tmp/browse-cache

COPY --from=workspace-dependencies /opt/mcp /opt/mcp
COPY --from=browse-binary /usr/local/bin/browse /usr/local/bin/browse
ENV PATH=/opt/mcp/node_modules/.bin:$PATH

USER browse
WORKDIR /home/browse

FROM node:24-alpine@sha256:44fce696f38ba8c987c4db89954051000bbd05ffd8d8659ba15ed4a8602e937f AS hugeicons

COPY --from=workspace-dependencies /opt/mcp /opt/mcp
USER 65534:65534
