---
type: design-discussion
repos:
  - identifier: "abdwhb-png/executor-setup (local checkout)"
    sha: 12821b64a34d7ba723a76b777c585489779fe03c
  - identifier: "UsefulSoftwareCo/executor"
    sha: 5d84c58647e3544b28347e23ac4a7b8a72c8f722
  - identifier: "Dokploy/mcp"
    sha: 9a1381a893930e2af6f5560504f780d83cd40c26
flow: design-discussion
---

# Design Discussion: Dokploy multi-account in Executor

## Summary of the Request

Connect several Dokploy accounts to the local self-host Executor without one Compose service per account. Keep credentials in Executor, keep the deployment containerized and portable, pin versions, and verify with real calls.

## Current State

No Dokploy app exists. `Dokploy/mcp` reads `DOKPLOY_URL` and `DOKPLOY_API_KEY` from the process environment and refuses to override its reserved `x-api-key` header, so one process can serve only one account. The user rejected the resulting one-service-per-account shape.

Executor already hosts apps with the needed seam: `langfuse` and `tailscale` on this instance use `provider.many()` + `accountRouter` + `liveOpenapiRouter`. Every Dokploy operation is secured by the `x-api-key` header, and `GET /project.all` is a safe authenticated read.

## Desired End State

One app named `dokploy`. Accounts are connected in the dashboard and selected per call with `{ accountId, input }`. Agents see Dokploy tools through Executor like any other app, and a scoped connection can limit which accounts and tools an agent uses. `compose.yaml` does not change.

## Scope

Included: app source (`package.json`, `index.ts`, `provider.ts`, `openapi.ts`, optionally a pinned `openapi.json`), deployment through the built-in Executor app's management tools, account connection and health check, tool discovery and read-only validation, and a short procedure in `README.md`.

Excluded: new containers, host binaries, systemd units, patches or forks of `Dokploy/mcp`, changes to Executor's org model, and connecting API keys in chat or source.

## Proposed End State Architecture

```diff
  compose.yaml                      # unchanged: no service, port or volume added
+ dokploy/
+   package.json                    # apps 0.0.1-beta.148
+   index.ts                        # defineApp + accountRouter + withApprovals
+   provider.ts                     # API key fields, x-api-key placement, health
+   openapi.ts                      # liveOpenapiRouter options, optional name allowlist
+   openapi.json                    # optional pinned document (1.83 MB)
```

```text
dashboard: connect account (base URL + API key)
  -> health: GET <base>/api/project.all with x-api-key
agent: call tool with { accountId, input }
  -> accountRouter picks that account's router
  -> liveOpenapiRouter fetches <base>/api/<operation>
  -> result returned through Executor
```

The OpenAPI document compiles once without credentials; each account contributes only its header placement and identity. This is the same structure as `langfuse`, which already bundles its document and derives `baseUrl` from an account field.

## Design Questions

### 1. Account scope: `user` or `app`

- `user` (`user: { accounts: { dokploy: provider.many() } }`): each caller links their own accounts. Scoped connections can restrict which linked user accounts an agent may use. Every agent needs links; ownership is explicit.
- `app` (`app: { accounts: { dokploy: provider.many() } }`): one set linked by an app manager serves everyone. Less setup, but app accounts do not appear in a connection's "Runs as" picker, so an agent cannot be limited to a subset of them.

Recommendation: `user`, because the request is about several accounts and the practical isolation mechanism on self-host is scoped connections. The same person can still link all Dokploy accounts once.

### 2. Tool surface: all operations or a curated allowlist

- All 604 operations via `liveOpenapiRouter`: no maintenance of a tool list, but a very large catalog for agents.
- `renameTools(liveOpenapiRouter(options), name => allowlist.has(name) ? name : undefined)`: omits tools without rewriting them; names come from `openapiToolNames(options)` before any account connects.
- Hand-written `query`/`mutation` tools: tightest control, highest maintenance, needed only if upstream schemas are unsuitable.

Recommendation: start with the full router, then apply a `renameTools` allowlist if `search` shows the catalog is too broad. This keeps generated inputs, credentials, and approvals intact.

### 3. OpenAPI document: bundled pin or live fetch

- Bundled `source: { document }`: tool names are deterministic; a 1.83 MB JSON file fits the source limits; `langfuse` already does this. Upstream API changes require redeploying the app.
- Live `source: { url }`: follows upstream changes automatically, cached with `freshFor: "5 minutes"` and `staleFor: "1 day"` by default. Tool names can shift after a refresh.

Recommendation: bundle the document for the first version, because this integration prioritizes deterministic behavior. Revisit if Dokploy changes its API often.

### 4. Approval policy for mutations

- `tool.kind === "mutation" ? always() : undefined`: every non-GET operation asks for approval. Matches both deployed OpenAPI apps.
- Only explicitly destructive operations: fewer prompts, but requires maintaining a name list and trusting read-only hints.

Recommendation: ask on every mutation, consistent with `langfuse` and `tailscale`.

### 5. Instance facts needed before connecting accounts

The `hosts` list, `allowedOrigin`, and `plain` base URL field are part of provider/app identity and are hard to change after accounts connect. Instances must be HTTPS; placed credentials are refused on plain HTTP except at loopback. The number of instances, their HTTPS origins, and logical labels must come from the user.

## Resolved Design Questions

- **One app, no Compose service per account.** A container per Dokploy account was explicitly rejected; the OpenAPI app needs no extra process.
- **Credentials live in Executor.** Base URL is a plain field, API key a secret field connected through the dashboard, never in chat or source.
- **No host dependency.** No host binary, host IP, systemd unit, or CLI is required; deployment uses the built-in Executor app's management tools because `executor` is not installed here.
- **Versions are pinned.** `apps` is pinned to `0.0.1-beta.148`, the framework version reported by the host.
- **Validation is behavioral.** A passing health check plus a real read call through Executor; configuration alone is not success.

## Patterns to Follow

| Pattern | Source | Proposed use |
| --- | --- | --- |
| `provider.many()` + `accountRouter` + `liveOpenapiRouter` | `langfuse/index.ts`, `tailscale/index.ts` in this instance | Same factory shape, with `user?.accounts.dokploy ?? []` |
| Per-account OpenAPI options with `baseUrl`, `securitySchemes`, `methods` | `tailscale/openapi.ts`, `langfuse/openapi.ts`; `executor-apps` `blitzapi/openapi.ts` | Bind `field: "apiKey"` to scheme `x-api-key`, `part: "value"`, `prefix: ""` |
| Secret field with `request` placement | `executor-apps` `nocrmio/index.ts:29-50` | `request: ({ apiKey }) => header("x-api-key", apiKey)`; required before `account.headers()` can be used |
| Mutation approvals | `langfuse/index.ts`, `tailscale/index.ts`, app-authoring skill | `withApprovals(router, tool => tool.kind === "mutation" ? always() : undefined)` inside the account callback |
| Deployment through built-in app tools | `tools.executor.appManagement.create` / `.deploy`, verified in this instance | Create files, deploy version, rediscover with `search`, call a tool |
| Local documentation and pinning | `compose.yaml`, `README.md`, `browse/PROCEDURE.md` | Add a short Dokploy section to `README.md`; no Compose edit needed |

Testing approach: there are no unit tests for the app because none exists yet. Verification is a health check on a connected account, `search "dokploy"` after deployment, one read-only call such as `project-all`, and checking that `accountId` selects the expected instance. The app-authoring skill states that a successful deploy compiles TypeScript but does not prove behavior.
