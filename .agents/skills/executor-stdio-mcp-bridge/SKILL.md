---
name: executor-stdio-mcp-bridge
description: Connect a stdio-only MCP server to a self-hosted Executor instance through a single containerized bridge. Use when an MCP tool must be available in Executor but its server speaks stdio, and the user requires portability, low RAM usage, and no per-agent MCP configuration.
license: MIT
metadata:
  version: "1.0"
---

# Executor stdio MCP bridge

Goal: expose a stdio-only MCP server as a streamable HTTP endpoint inside the Executor Docker network, then import it once into Executor. No agent receives a local MCP entry. No host path, host binary, host IP, or host service is required.

## When to Use

- The MCP server is stdio-only and must be callable through Executor.
- The user expects the same model as other services in the project: a Compose service, named volumes, automatic restart.
- Several agents use Executor: one shared bridge, not one bridge per agent.
- RAM is a constraint.

## When Not to Use

- The server already exposes streamable HTTP: import the URL directly, with no bridge.
- The tool comes from the Executor catalog or is a remote HTTP MCP: use `apps.install` or `apps.importCustom`.
- The user explicitly accepts a dependency on a host binary or host service.

## Inputs

- Service name and the stdio command to run inside the container.
- Exact versions of the MCP server and the bridge, plus the base image digest.
- Internal HTTP port and, if the server has one, the relay port.
- HTTP origin to add to `EXECUTOR_URL_ALLOW_HTTP_ORIGINS`.
- Executor app name and whether browser pairing is needed.

## Hard rules

1. **Container-first.** No `systemd --user`, no `~/.local/bin`, no hard-coded WSL IP, no manual script to rerun at boot. Compose owns the lifecycle.
2. **No agent configuration.** Tools reach the user only through Executor. Never write an MCP entry into an agent config.
3. **One shared stateless bridge.** Do not enable `--stateful` unless a measured latency need justifies it. The bridge stays a single process; stdio children live only for the duration of a call.
4. **RAM before runtime preference.** Measure before choosing. On this machine supergateway uses less RAM at rest than mcp-proxy; mcp-proxy is justified only when inbound authentication is required.
5. **Pin everything.** Image by digest, packages by exact version. Never install an unpinned package.
6. **No public exposure.** Publish the relay port on `127.0.0.1` only. The browser-to-relay link is not encrypted: use localhost or Tailscale.
7. **Validate with real calls.** Require a health check and a call made from Executor before claiming completion. State what was not tested.

## Procedure

1. **Classify the transport.** If the server already speaks streamable HTTP, import its URL and stop. Otherwise continue.
2. **Verify the relay can live in the container.** If `browse mcp` starts the relay on demand and reaches it at `127.0.0.1`, keep the relay, MCP server, and bridge in the same container. Expose the relay to the extension only, with `hostname 0.0.0.0` and a pinned port.
3. **Create the Compose service.** Pinned image, non-root user, `read_only`, `cap_drop: ALL`, health check on `/health`, named XDG volumes, `restart: unless-stopped`, bridge started with `--outputTransport streamableHttp --port <port> --streamableHttpPath /mcp --healthEndpoint /health`, without `--stateful`. Pre-create the mounted directories with the correct owner in the image, otherwise the first start fails with `Permission denied`.
4. **Wire Executor.** Add `http://<service>:<port>` to `EXECUTOR_URL_ALLOW_HTTP_ORIGINS`, then restart Executor.
5. **Import the app.** Check that it does not already exist, then call `apps.importCustom` with `{ source: { kind: "mcp", name, url } }`.
6. **Pair if needed.** Once per browser profile: run the pairing command inside the container, enter `localhost:<relay-port>` and the code in the extension. The pairing state must live in volumes so it survives a restart.
7. **Validate.** Health 200 over the Compose network, a status tool called from Executor, then one read-only tool call. Report remaining uncertainty.

## Known failure cases

- `Permission denied` on first start: mounted XDG directories were not present with the correct UID in the image.
- `UID is not unique`: the chosen UID belongs to the base image; pick a free one.
- Relay port occupied by a host binary: stop that process before starting the container.
- The bridge has no inbound authentication: never publish it beyond loopback.
- The address printed by the relay is the container IP: use `localhost:<port>` from the browser, not that IP.
