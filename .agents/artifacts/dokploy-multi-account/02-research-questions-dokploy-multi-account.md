---
type: research-questions
repos:
  - identifier: "abdwhb-png/executor-setup (local checkout)"
    sha: 12821b64a34d7ba723a76b777c585489779fe03c
  - identifier: "UsefulSoftwareCo/executor"
    sha: 5d84c58647e3544b28347e23ac4a7b8a72c8f722
  - identifier: "Dokploy/mcp"
    sha: 9a1381a893930e2af6f5560504f780d83cd40c26
flow: design-discussion
---

# Research Questions: Dokploy multi-account Executor app

## Key Context Pointers

- Local integration checkout: `/home/abdwhb/engineering/shared-services/executor/` — `compose.yaml`, `README.md`, `browse/Dockerfile`, `browse/PROCEDURE.md`, `.agents/skills/executor-stdio-mcp-bridge/SKILL.md`
- Running self-host: `2.0.0-beta.79`; framework reported as `0.0.1-beta.148` via `tools.executor.framework.release`
- Executor docs: https://executor.sh/docs/build/accounts , https://executor.sh/docs/concepts/providers-and-accounts , https://executor.sh/docs/mcp/scoped-connections
- Executor source: https://github.com/UsefulSoftwareCo/executor (MIT), `apps` / `apps/openapi` modules
- Dokploy MCP: https://github.com/Dokploy/mcp , npm `@ahdev/dokploy-mcp@1.6.0`, `src/utils/clientConfig.ts`, `src/utils/apiClient.ts`, `src/generated/tools.ts`
- Dokploy OpenAPI: https://docs.dokploy.com/openapi.json (604 paths, `x-api-key` header scheme)
- Compose constraint from request: no new service per Dokploy account

## Questions

1. What exact API does the installed framework version expose for declaring a provider with a `.many()` account slot, including field types (`plain`, `string`, `object`, `header`), secret versus plain fields, and how `account.headers()` is built? Verify against the running `0.0.1-beta.148` framework or its source at the pinned SHA, not just documentation examples.

2. What is the exact signature of `liveOpenapiRouter` and `accountRouter` in that framework: supported options (`source`, `allowedOrigin`, `baseUrl`, `securitySchemes`, `methods`, `oauth`, `cache`, `fetch`, `signal`, `account`), the precise shape of `methods` for an `apiKey` header scheme, how per-account routers are combined, and how a caller passes `accountId` with `input`?

3. What does the Dokploy OpenAPI spec actually contain that matters for this app: full path/operation count, operation IDs for read-only calls such as `project/all`, the `x-api-key` security scheme definition, the server URL template, and whether the spec is stable enough to fetch live at app startup versus pin a local copy?

4. How does this self-host instance install and version a custom TypeScript app (app source workspace, Git or URL import, publishing/installing, accounts tab), and what do `EXECUTOR_APPS_ALLOW_PRIVATE_FETCH` and allowed HTTP origins change for app source fetching and runtime calls?

5. How are app accounts stored and selected on self-host Executor: are account secrets organization-wide or per-user, how do scoped connections restrict which accounts an agent may use, and what does a health check on an account actually verify?

6. Which capabilities of `Dokploy/mcp` (56 curated project/application/PostgreSQL/MySQL tools, response formatting, error handling) would be lost by switching to the raw OpenAPI router, and what is the project's license status for reuse?

7. Which conventions in the local checkout must a new app follow to stay consistent (pinning by digest/exact version, `restart: unless-stopped`, health checks, backup of secrets, README procedure style), and is there any existing Executor-app example in the workspace to reuse rather than creating a new pattern?
