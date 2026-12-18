---
date: 2026-11-30T23:40:14+01:00
repos:
  - identifier: "abdwhb-png/executor-setup (local checkout)"
    sha: 12821b64a34d7ba723a76b777c585489779fe03c
  - identifier: "UsefulSoftwareCo/executor"
    sha: 5d84c58647e3544b28347e23ac4a7b8a72c8f722
  - identifier: "Dokploy/mcp"
    sha: 9a1381a893930e2af6f5560504f780d83cd40c26
topic: "Dokploy multi-account integration in Executor"
type: research
tags: [research, executor, dokploy, openapi, accounts]
status: complete
flow: design-discussion
---

# Research: Dokploy multi-account integration in Executor

## Research Question

1. What exact framework API declares a provider with a `.many()` account slot, plain/secret fields, and `account.headers()`?
2. What are the exact signatures of `accountRouter`, `liveOpenapiRouter`, and `methods` for an `x-api-key` header scheme?
3. What does the Dokploy OpenAPI document contain that matters for this app (operations, security scheme, server URL, read-only call)?
4. How does this self-host instance install and deploy a custom TypeScript app?
5. How are accounts stored and selected, and what can a health check prove?
6. What would be lost by replacing `Dokploy/mcp` with the raw OpenAPI router, and what is its license?
7. Which local conventions must the new app follow, and is there an existing example to reuse?

## Research Methodology

Facts come from live calls to the running Executor instance (`2.0.0-beta.79`, framework `0.0.1-beta.148`), its deployed app source, current official docs, and pinned upstream source. Framework signatures come from `tools.executor.framework.describe`, not from documentation examples. The authoritative framework reference is the published `apps@0.0.1-beta.148` package: its `framework-reference.json` matches the host digest `704608…ef944`. The pinned `UsefulSoftwareCo/executor` commit is the host repository and does not contain `packages/apps/**`, so source-level claims come from the published `.d.ts`/bundled JS and from `executor-apps` examples. Dokploy facts come from the OpenAPI document and the `Dokploy/mcp` source at commit `9a1381a`. Checks actually run are listed under "Checks run"; nothing below is claimed as a passing test unless it appears there.

## Summary

One Executor app can serve several Dokploy accounts without any new Compose service. The framework already ships all three pieces: a `provider.many()` account requirement, `accountRouter` to merge per-account routers, and `liveOpenapiRouter` to compile an OpenAPI document once without credentials. This instance already runs two deployed apps with exactly that shape — `langfuse` and `tailscale` — so the pattern is proven here rather than hypothetical.

`Dokploy/mcp` cannot do this. It reads `DOKPLOY_URL` and `DOKPLOY_API_KEY` from the process environment, writes `x-api-key` into a shared Axios client, and explicitly refuses custom headers that try to override `x-api-key`. One process means one instance and one token; multi-account would mean one process per account. Its README at the pinned commit advertises 508 tools in 49 categories, while `src/generated/tools.ts` defines 604; the earlier "56 tools" figure is stale. The repository license file is Apache-2.0.

The Dokploy OpenAPI document is a clean fit: 604 paths, 604 operations, every operation secured by the scheme key `x-api-key` (header `x-api-key`), and a placeholder server URL ending in `/api`. An account needs a plain base URL and a secret API key; the app sets `baseUrl` to `<instance>/api`, `allowedOrigin` to the instance origin, and binds the secret with a `CredentialBinding`. `GET /project.all` (`project-all`) is the natural read-only health probe and validation call.

The main trade-off is tool surface and setup rigidity, not feasibility. A raw OpenAPI router exposes all 604 operations; `renameTools` can omit tools without rewriting them. Provider identity freezes the field schema and provider name once accounts connect, and the `hosts` list and `allowedOrigin` must include every Dokploy instance before the first account is connected. A placed `x-api-key` is sent only over HTTPS, except to loopback on an instance that allows private fetch.

## Detailed Findings

### 1. `Dokploy/mcp` is single-account by construction

`ConfigManager.loadConfig()` reads `process.env.DOKPLOY_URL` and `process.env.DOKPLOY_API_KEY` (`src/utils/clientConfig.ts:82-89`). `parseCustomHeaders()` rejects any custom header named `x-api-key`, `content-type`, or `accept` (`clientConfig.ts:14,43-45`). `src/utils/apiClient.ts:20-30` builds one Axios instance with `"x-api-key": config.authToken` and a `baseURL` of `${DOKPLOY_URL}/api` (`apiClient.ts:31-33`). HTTP mode adds `/mcp`, `/sse`, and `/messages` but does not read credentials from requests.

```text
one MCP process
  └── process.env.DOKPLOY_URL + DOKPLOY_API_KEY
        └── one Axios client {"x-api-key": token}, baseURL <url>/api
              └── 604 generated tool definitions / 508 advertised tools
```

There is no request-level account selector to hook into. Running it under Executor therefore forces one service per account, the shape the user rejected.

Licensing: `LICENSE` at the pinned commit is Apache-2.0 ("Copyright 2026 Dokploy Technologies, Inc."). The GitHub license API reports `NOASSERTION`, which reflects detection, not the file contents.

#### Testing Patterns

Upstream has `src/server.test.ts`, `src/utils/clientConfig.test.ts`, `src/utils/apiError.test.ts`, `src/utils/redactSensitive.test.ts`, and `src/utils/responseFormatter.test.ts`. These files were located in the repository tree but not read or run during this research. No test in `executor-apps` uses `liveOpenapiRouter` together with `accountRouter`; the production example there is app source, not a test. No tests were written or run for the Dokploy app, because no app exists yet.

### 2. Executor already has the multi-account OpenAPI seam

Two deployed apps on this instance use `provider.many()` + `accountRouter` + `liveOpenapiRouter`: `langfuse` (app `app_9dd9ff4b-...`, package `apps@0.0.1-beta.140`) and `tailscale` (app `app_c5511399-...`, same package version). The `cloudflare-api` app shows the same `accountRouter` pattern with `mcpRouter`. Their source was read through `tools.executor.appManagement.sourceDisplay`; the framework contracts below were read from `framework.describe` at the host's current version.

```mermaid
flowchart LR
  A[Account 1 via dashboard] --> R[accountRouter]
  B[Account 2 via dashboard] --> R
  R --> D1[liveOpenapiRouter for account 1]
  R --> D2[liveOpenapiRouter for account 2]
  D1 --> T[One tool name, { accountId, input }]
  D2 --> T
  S[OpenAPI document] --> C[Credential-free compile, cached once]
  C --> D1
  C --> D2
```

The document is fetched once without credentials and compiled into a shared router; credentials are applied per call from the selected account. No process is started per account, so there is no new container and no extra RAM beyond the existing Executor process.

```ts
// shape verified in langfuse/index.ts and tailscale/index.ts
export default defineApp(
  { user: { accounts: { dokploy: dokploy.many() } } },
  async ({ user, cache, fetch, signal }) => ({
    tools: await accountRouter(
      user?.accounts.dokploy ?? [],
      (account) =>
        withApprovals(
          liveOpenapiRouter({ ...options(account), cache, fetch, signal, account }),
          (tool) => (tool.kind === "mutation" ? always() : undefined),
        ),
      { signal },
    ),
  }),
);
```

`accountRouter`'s own description states: calls take `{ accountId, input }`; matching names are merged; each branch keeps its own input schema, credentials, approval and output validation; an empty selection exposes no tools; one failing account does not hide the others' tools.

### 3. Exact framework contracts at `0.0.1-beta.148`

Reference digest: `704608554929ec2297ee38994a77bfbe649940b6c8260a0f8040d9ef185ef944`.

| Symbol | Verified contract |
| --- | --- |
| `accountRouter` | `<Account extends { id: string }, Query, Mutation>(accounts: readonly Account[], discover: (account) => RouterDeclaration | Promise<RouterDeclaration>, options: { signal: AbortSignal }): Promise<RouterDeclaration>` |
| `Provider.many()` | `(): ManyAccounts<Auth>` — zero or more accounts, no I/O |
| `defineProvider` | `<const Auth>({ health, ...options }: ProviderOptions<Auth>): Provider<Auth>`; `hosts` entries are exact hosts, `host:port`, or `*.domain` for one subdomain level |
| `secrets` | `{ label, guide?, fields: ObjectSchema<F>, request?: (fields) => Placement | Placement[] }`; `header(name, value)`, `query`, `bearer`, `basic`, `base64`, `t` are the placements |
| `liveOpenapiRouter` | `(options: OpenapiSourceOptions): RouterDeclaration` — synchronous, no I/O during construction |
| `OpenapiSourceOptions` | `source:{url}|{document}`, `allowedOrigin: string | readonly string[]`, `securitySchemes: Record<string, JsonObject>`, `baseUrl?`, `pathPrefix?`, `kinds?`, `fallbackSecurity?`, `patches?`, `freshFor?`, `staleFor?`, plus `cache`, `methods`, `oauth`, `account?`, `parameterDefaults?`, `signal?`, `fetch?` |
| `CredentialBinding` | `{ scheme: string, field: string, part: "value" \| "username" \| "password", prefix: string }` |
| `renameTools` | `<Query, Mutation>(source: RouterDeclaration, rename: (name: string) => string \| undefined): RouterDeclaration`; returns `undefined` to omit a tool, and works with `liveOpenapiRouter` |
| `health` | `async ({ account, fetch, signal, deadline }) => …`; return passes, `ProviderError` classifies the failure, `accountInfo` names the upstream account |

Two constraints matter for the provider declaration. `account.headers()` throws when the auth method declares no `request`, and a provider that declares `request` must declare `hosts`; the API-key method therefore needs `request: ({ apiKey }) => header("x-api-key", apiKey)` and a `hosts` list covering every Dokploy instance. The document download for `source.url` uses the cache load context's fetch with a 40 MB cap; `options.fetch` is used by `openapiToolNames`, not by the router's own download in this version. Cache defaults are `freshFor: "5 minutes"` and `staleFor: "1 day"` in the bundled source, although the npm README says five minutes stale.

`withApprovals(liveOpenapiRouter(options), (tool, name) => …)` is the documented way to require approval on mutations. The app-authoring skill says to wrap each account's router inside the `accountRouter` callback so each account keeps its own tool hints.

`openapiToolNames(options)` can list the exact generated tool names and skipped operations from the definition alone, before any account connects. `pathPrefix`, `kinds`, and `patches` handle definitions the app cannot edit.

### 4. Dokploy's OpenAPI document fits the router

Facts from `https://docs.dokploy.com/openapi.json` (local copy `/tmp/opencode/dokploy-openapi.json`):

| Fact | Value |
| --- | --- |
| Paths / operations | 604 / 604 |
| Server | `https://your-dokploy-instance.com/api` |
| Security schemes | `apiKey` and `x-api-key`, both `type: apiKey`, `in: header`, `name: x-api-key` |
| Scheme actually used | `x-api-key` for all 604 operations |
| Read-only probe | `GET /project.all`, operationId `project-all`, no parameters, responses 200/400/401/403/404/500 |
| 200 response schema | `object` with no declared properties — too weak to validate against |

`Dokploy/mcp` appends `/api` to the configured URL (`apiClient.ts:31-33`), so the app's `baseUrl` should be `<instance origin>/api`. The matching OpenAPI options are:

```ts
export const options = (baseUrl: string, origin: string) => ({
  source: { url: "https://docs.dokploy.com/openapi.json" },
  allowedOrigin: origin,
  baseUrl: `${baseUrl.replace(/\/+$/, "")}/api`,
  securitySchemes: {
    "x-api-key": { type: "apiKey", in: "header", name: "x-api-key" },
  },
  methods: {
    apiKey: [{ scheme: "x-api-key", field: "apiKey", part: "value", prefix: "" }],
  },
  oauth: [],
}) satisfies OpenapiToolNamesOptions;
```

Only the scheme key used by operations (`x-api-key`) should be listed; the skill says a security alternative naming an undeclared scheme is ignored, and an operation whose every alternative is undeclared is left out. Listing both component keys without binding the second would risk dropping tools.

The document is 1,828,347 bytes with 57 distinct tags. Bundling it as `source: { document }` fits the 16 MiB source limit, and JSON files are excluded from the 2 MB per-file cap; `langfuse` already bundles its OpenAPI JSON this way. Fetching it live caches the compiled revision with `freshFor: "5 minutes"` and `staleFor: "1 day"` by default, so upstream naming changes eventually appear as tool-name changes unless the app sets longer freshness or pins the document.

Health check shape (verified against the spec and the `Dokploy/mcp` transport):

```ts
async health({ account, fetch, signal }) {
  const res = await fetch(`${origin(account.fields.baseUrl)}/api/project.all`, {
    signal,
    headers: { ...account.headers(), Accept: "application/json" },
  });
  if (!res.ok) throw new ProviderError({ reason: res.status === 401 ? "unauthorized" : "unavailable", status: res.status });
  return {};
}
```

### 5. Account scope, ownership, and connections constrain the design

On self-host, the built-in docs and the app-authoring skill agree: `user` accounts belong to the person who connected them, and personal account management checks ownership even for admins. An `app` account is linked once by someone with app-edit access and serves everyone through the app; callers cannot choose or replace it. A `.many()` slot accepts zero or more accounts; calls choose one with `accountId`.

Transport limits apply before any account is connected. Placed credentials go only over HTTPS; plain HTTP is refused with `credential_transport` except to a loopback address on an instance that lets apps reach private addresses. This instance sets `EXECUTOR_APPS_ALLOW_PRIVATE_FETCH=true`, which covers loopback only, not a LAN address such as `http://192.168.x.x`. A Dokploy instance reachable only over LAN HTTP therefore cannot receive the `x-api-key` placement; it needs HTTPS, or a loopback tunnel, or an unauthenticated app variant without `hosts`/`request`.

Provider identity is derived from the whole definition except `hosts` and setup help, including `name`, labels, and request placements. Changing `plain()`/`raw()` marking, `request`, or the name after accounts connect creates a new provider and forces reconnection. Adding a host to a provider that already declares hosts also requires reconnecting every account, because each account records the hosts it was connected for.

Scoped connections (`/mcp?connection=<id>`, dashboard-only) limit an agent to specific apps, linked **user** accounts, tools, and events. App-scoped accounts do not appear in the "Runs as" picker. PATs and the local server key are refused on scoped URLs; OAuth is required. This means: if per-agent Dokploy separation matters, `user` accounts plus scoped connections give finer control; if a shared set of accounts is wanted, `app.accounts` with `.many()` is simpler but agents cannot be restricted to a subset of those accounts by a connection.

The live instance currently has no scoped connections; the single group `Less Secure` contains one member. Self-host still supports one organization only.

### 6. Apps are created and deployed inside Executor; the host CLI is absent

`which executor` returned "not found" on this machine. The working path is the built-in Executor app's management tools, whose exact signatures were discovered with `tools.search`:

- `tools.executor.framework.release` → `0.0.1-beta.148`
- `tools.executor.appManagement.create` → `{ name, files: [{path, content}] }`
- `tools.executor.appManagement.deploy` → `{ path: { app }, body: { files } }`
- `tools.executor.appManagement.sourceDisplay` → `{ path: { app } }` (used to read `langfuse`, `tailscale`, `cloudflare-api`)

Official docs describe the equivalent CLI path (`executor apps login --host`, `executor apps create --files`, `executor apps deploy --app … --files`) for machines that have the CLI. Deployment compiles TypeScript but does not by itself prove a tool works: the docs and the app-authoring skill both require rediscovering tools with `search` after a deploy and calling one to verify behavior.

On self-host, a failed build leaves the active version running; a successful deploy creates an immutable version and new calls use it once active. Source limits: 4,096 code files, 16 MiB combined code/public bytes, 2 MB per app-owned TS/JS file.

### 7. Tool surface is the real product choice

A raw `liveOpenapiRouter` over the Dokploy document exposes 604 operations, all bound to one `x-api-key` credential. `Dokploy/mcp` advertises 508 tools in 49 categories and offers process-wide filters (`DOKPLOY_TOOL_PRESET`, `DOKPLOY_ENABLED_TAGS`, `DOKPLOY_DISABLED_TAGS`); `src/generated/tools.ts` at the pinned commit contains 604 `name:` entries.

Executor can reduce that surface without writing custom tools. `renameTools(source, rename)` accepts a discovered router, including `liveOpenapiRouter`, and returns `undefined` from `rename` to omit a tool. An allowlist of generated names can be built before any account connects with `openapiToolNames(options)`, which also reports skipped operations. This keeps the same inputs, credentials, approvals and output validation as the generated tool. Writing explicit `query`/`mutation` tools remains an option when the upstream naming or schema is unsuitable.

Both approaches avoid a container per account. The `withApprovals` rule `tool.kind === "mutation" ? always() : undefined` is the local convention in both deployed OpenAPI apps and should apply to Dokploy's deploy/delete operations; with curation, wrap the filtered router so each account keeps its own tool hints.

### 8. Local conventions and checks run

The local checkout pins the Executor image by digest, uses `restart: unless-stopped`, exposes only localhost ports, keeps named volumes, and documents every integration in `README.md` with the exact verification performed. Containerized integrations (`youtube-transcript`, `hugeicons`, `browse`) exist where a stdio server needs an HTTP bridge; none is needed for the OpenAPI app. `EXECUTOR_APPS_ALLOW_PRIVATE_FETCH=true` is already set and applies to all apps in the instance.

Checks run during this research:

| Check | Result |
| --- | --- |
| `tools.executor.framework.release` | `0.0.1-beta.148` |
| `tools.executor.framework.describe` on OpenAPI/account symbols | Signatures and types in section 3 returned successfully, reference digest stable |
| `tools.executor.framework.describe` on `apps.renameTools` | `(source, rename: (name) => string \| undefined)` confirmed; omitting tools is supported on `liveOpenapiRouter` |
| `tools.executor.appManagement.list` | 16 apps; `langfuse` and `tailscale` have `cardinality: many` API-key accounts |
| `tools.executor.appManagement.sourceDisplay` on three apps | Real `accountRouter` + `liveOpenapiRouter`/`mcpRouter` source read |
| `tools.executor.apps.list` | Confirmed absent; `appManagement.list` is the working path |
| `which executor` | "not found" |
| OpenAPI JSON parsed locally | 604 paths/operations, scheme `x-api-key` on all, 57 tags, 1,828,347 bytes |
| `Dokploy/mcp` source at pinned SHA | Env-only config, reserved `x-api-key`, `<url>/api` baseURL, Apache-2.0 LICENSE |
| `curl https://executor.sh/{,docs/}llms.txt` | HTTP 200; official docs fetched as `.md` |

No real Dokploy account was connected and no Dokploy API call was made; the user has not supplied instance URLs, and credentials must be connected in the dashboard.

## Code References

| Area | Source | Role |
| --- | --- | --- |
| Framework contracts | `framework.describe` at `0.0.1-beta.148`, digest above | Exact signatures for `accountRouter`, `Provider.many`, `secrets`, `liveOpenapiRouter`, `OpenapiSourceOptions`, `CredentialBinding` |
| Published framework | npm `apps@0.0.1-beta.148` tarball, `framework-reference.json` | Authoritative reference matching the host digest; `.d.ts` line references for placements and host rules |
| Tool curation | `apps.renameTools`, `apps/openapi.openapiToolNames` | Omit generated tools by returning `undefined`; list generated names before any account connects |
| OpenAPI + account example | `executor-apps@4b49d5c8…`, `packages/blitzapi/index.ts` and `openapi.ts` | Production example with `.many()`, `accountRouter`, `x-api-key` binding and mutation approvals |
| Secret field example | `executor-apps@4b49d5c8…`, `packages/nocrmio/index.ts:29-50` | `plain` field, secret token, `header("x-api-key", token)`, `account.headers()` in health |
| Live OpenAPI + accounts example | `langfuse` app `app_9dd9ff4b-…`: `index.ts`, `openapi.ts`, `package.json` | Per-region `baseUrl`, `methods` binding, approvals, `accountRouter` |
| Live OpenAPI + accounts example | `tailscale` app `app_c5511399-…`: `index.ts`, `openapi.ts` | `securitySchemes` and `methods` for a bearer API key |
| Live `accountRouter` + MCP example | `cloudflare-api` app `app_4c0cfd0a-…`: `index.ts`, `provider.ts` | `{ accounts: { service: provider.many() } }` variant |
| Dokploy MCP | `src/utils/clientConfig.ts`, `src/utils/apiClient.ts`, `src/generated/tools.ts`, `README.md`, `LICENSE` | Single-account proof, tool count, license |
| Dokploy API | `https://docs.dokploy.com/openapi.json` | Operations, security, `project-all` |
| Official docs | `/docs/llms.txt` entries `build/accounts`, `build/import`, `apps/add`, `apps/versions`, `mcp/scoped-connections`, `concepts/providers-and-accounts` | Framework behavior and deployment rules |
| Local checkout | `compose.yaml`, `README.md`, `browse/PROCEDURE.md` | Existing integration conventions |

Coverage is exhaustive for the framework calls and the local examples inspected; upstream tests were located but not read, and no Executor source file was checked line by line because the host's own reference is authoritative for its version.

## Architecture Documentation

The intended runtime shape is one stateless Executor app: the OpenAPI document is fetched and compiled without credentials, each connected Dokploy account contributes a router with its own `x-api-key` placement, and an agent calls a tool with `{ accountId, input }`. Credentials stay in Executor's encrypted account store. The Compose file does not change: there is no new service, port, volume, or host binary. Scoped connections remain the per-agent isolation layer; groups only control who can use an app.

The design decisions left for the next phase are account scope (`user` vs `app`), tool-surface breadth (full 604 operations vs curated subset), how to enumerate instance hosts before the first connection, and approval rules for mutations. None of these require a second container.

## Open Questions

1. How many Dokploy instances/accounts exist, and what are their base URLs and labels? API keys must be connected through the dashboard.
2. Are the instances HTTPS? A placed `x-api-key` is refused on plain HTTP except at loopback, so LAN-only HTTP instances change the design.
3. Should agents each link their own accounts (`user`) or share one linked set (`app`)? This determines whether scoped connections can restrict accounts per agent.
4. Expose all 604 operations, or filter them with `renameTools` against a name allowlist from `openapiToolNames`? If filtered, which operations are in scope?
5. Can every instance host be listed in `hosts` and `allowedOrigin` before the first account connects? Instances under arbitrary domains make later additions require reconnection.
6. Bundle the 1.83 MB OpenAPI JSON as `source: { document }`, or fetch it live with long `freshFor`/`staleFor`? Bundling pins tool names; live fetching follows upstream changes.
