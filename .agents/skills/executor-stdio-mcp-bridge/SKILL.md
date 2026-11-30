---
name: executor-stdio-mcp-bridge
description: Use when adding or maintaining a shared containerized bridge for a stdio-only MCP server in self-hosted Executor, without configuring MCP separately for each agent.
license: MIT
metadata:
  version: "1.1"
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
5. **Pin build inputs.** Pin base images by digest and direct server packages by exact version. For Node services, keep the Supergateway pin and shared MCP overrides in the root `package.json`. Use the root lockfile for installs. Verify the digest of any separately downloaded binary before installing it.
6. **No public exposure.** Publish the relay port on `127.0.0.1` only. The browser-to-relay link is not encrypted: use localhost or Tailscale.
7. **Validate with real calls.** Require a health check and a call made from Executor before claiming completion. State what was not tested.

## Procedure

1. **Classify the transport.** If the server already speaks streamable HTTP, import its URL and stop. Otherwise continue.
2. **Verify the relay can live in the container.** If `browse mcp` starts the relay on demand and reaches it at `127.0.0.1`, keep the relay, MCP server, and bridge in the same container. Expose the relay to the extension only, with `hostname 0.0.0.0` and a pinned port.
3. **Use the shared Node build when the bridge needs npm.** Register the service as a root npm workspace. Declare its direct dependencies there, including Supergateway when it provides the bridge. Reuse the root version policy and `.npmrc`, then regenerate the root lockfile with `sfw npm install --package-lock-only`. Include the workspace manifest in the root `.dockerignore` allowlist and the Dockerfile's manifest copies. Reuse `workspace-dependencies` and set `MCP_WORKSPACE` to the service workspace in Compose. Copy the installed tree into the service's runtime image and use the paths in that image for both the bridge and stdio commands. Use Hugeicons as the example for an npm-only server, and Browse as the example when an independently versioned binary needs its own build stage.
4. **Create the Compose service.** Run it as non-root with `read_only`, `cap_drop: ALL`, a health check on `/health`, and `restart: unless-stopped`. Start Supergateway with `--outputTransport streamableHttp --port <port> --streamableHttpPath /mcp --healthEndpoint /health`. Use named volumes when state must survive recreation, and prepare their mount paths with the runtime UID in the image.
5. **Wire Executor.** Add `http://<service>:<port>` to `EXECUTOR_URL_ALLOW_HTTP_ORIGINS`. If the origin changed, recreate the Executor container within the approved deployment scope so it loads the new environment.
6. **Import the app.** Check that it does not already exist, then call `apps.importCustom` with `{ source: { kind: "mcp", name, url } }`.
7. **Pair if needed.** Run the pairing command inside the container once per browser profile. Use `localhost:<relay-port>` and the code in the extension. Store pairing state in a named volume.
8. **Validate.** Build the targeted image. Check that it starts without host `node_modules` and only installs the dependencies of the selected workspace. Verify health and MCP tool discovery, then use Executor to make a representative read-only call. For a paired browser, verify the connection and list tabs after recreation. Report which checks ran and which remain open.

## Known failure cases

- `Permission denied` on first start: mounted XDG directories were not present with the correct UID in the image.
- `UID is not unique`: the chosen UID belongs to the base image; pick a free one.
- Relay port occupied by a host binary: stop that process before starting the container.
- The bridge has no inbound authentication: never publish it beyond loopback.
- The address printed by the relay is the container IP: use `localhost:<port>` from the browser, not that IP.
