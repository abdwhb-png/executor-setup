# Browse through Executor — procedure

The browse relay, the `browse mcp` stdio server, and `supergateway` run in one container. Executor calls `http://browse:8000/mcp`. No agent has a local MCP entry.

## Build and start

Run the Docker Compose commands in this procedure from the repository root, where `compose.yaml` is located.

```sh
docker compose build browse
docker compose up -d browse
docker compose ps browse
```

If a host browse binary still holds port 19988, stop it before starting the container.

The build installs Supergateway from the Browse workspace using the root `package-lock.json`. It fetches the Browse binary in a separate stage. When updating Browse, update `BROWSE_VERSION` and both npm tarball integrities in the root Dockerfile, then update the image tag in `compose.yaml`. The amd64 build uses the baseline binary for CPUs without AVX2. Socket Firewall guards npm downloads during the build.

## Pair a browser

```sh
docker compose exec browse browse pair
```

In Chrome, open **Extensions → browse → Options → advanced** (or **Pair with a code**) and enter:

- Relay address: `localhost:19988`
- Pairing code: the code printed above, valid for 10 minutes
- Click **Connect**

Repeat for each browser profile. Verify with:

```sh
docker compose exec browse browse pair --list
```

To remove a profile: `docker compose exec browse browse pair --revoke <target>`.

## Verify from Executor

- `tools.browse.status` must return `connected: true`.
- `tools.browse.tabs` must answer without error.
- `docker compose exec browse browse status` gives the relay state directly.

## Restore

The volumes `executor-local-browse-config`, `executor-local-browse-data`, and `executor-local-browse-state` hold the token, hostname, and pairings. Back them up together with Executor. After a restore, the `Browse` app lives in the `executor-local-data` volume: do not import it again if it already exists.

## Constraints

- Never publish port 19988 publicly: browse does not encrypt the extension-to-relay link.
- Do not add `--stateful`: the bridge must stay stateless for RAM reasons.
- Do not configure browse in agents; everything goes through Executor.
