---
type: request
repos:
  - identifier: "abdwhb-png/executor-setup (local checkout)"
    sha: 12821b64a34d7ba723a76b777c585489779fe03c
  - identifier: "UsefulSoftwareCo/executor"
    sha: 5d84c58647e3544b28347e23ac4a7b8a72c8f722
  - identifier: "Dokploy/mcp"
    sha: 9a1381a893930e2af6f5560504f780d83cd40c26
---

# Original Request: Dokploy MCP with multiple accounts in Executor

Integrate Dokploy into the local self-hosted Executor so that **several Dokploy accounts/instances** are usable from one integration. The user explicitly rejects the "one Compose service per Dokploy account" shape.

Desired end state discussed so far:

- One Executor app backed by the Dokploy OpenAPI, using a `provider.many()` account slot so each call selects an account with `{ accountId, input }`. No per-account container, no per-agent MCP config, no host binary, no systemd unit.
- Credentials stored as Executor account secrets (connected in the dashboard), never pasted in chat or committed to the repo.
- Pin any image/package by digest or exact version. Preserve the existing containerized integration pattern used by `youtube-transcript`, `hugeicons`, and `browse` where a container is genuinely needed.
- Validate with real calls from Executor (not configuration alone): health check plus a read-only call such as `project/all`, and verify account selection works.

Constraints already established in the conversation:

- Self-host Executor supports one organization only; groups and scoped connections are the in-instance isolation mechanisms.
- `Dokploy/mcp` reads `DOKPLOY_URL` and `DOKPLOY_API_KEY` from `process.env` at startup; custom headers cannot override the reserved `x-api-key`. A single MCP process cannot switch accounts per request.
- Dokploy OpenAPI: `https://docs.dokploy.com/openapi.json`, 604 paths, `x-api-key` header security scheme, server URL template `https://your-dokploy-instance.com/api`.
- Executor framework version reported by the running instance: `0.0.1-beta.148`; self-host image `2.0.0-beta.79`.
- The OpenAPI approach may expose 604 operations versus 56 curated tools in `Dokploy/mcp`; tool-surface breadth is an open design choice, not a settled decision.

## Source Pointers

- Local Compose and docs: `/home/abdwhb/engineering/shared-services/executor/compose.yaml`, `/home/abdwhb/engineering/shared-services/executor/README.md`, `/home/abdwhb/engineering/shared-services/executor/browse/PROCEDURE.md`
- Local skill: `/home/abdwhb/engineering/shared-services/executor/.agents/skills/executor-stdio-mcp-bridge/SKILL.md`
- Dokploy MCP source: https://github.com/Dokploy/mcp — `src/utils/clientConfig.ts`, `src/utils/apiClient.ts`, `src/http-server.ts`, `src/generated/tools.ts`; npm `@ahdev/dokploy-mcp@1.6.0`
- Dokploy OpenAPI: https://docs.dokploy.com/openapi.json (local copy `/tmp/opencode/dokploy-openapi.json`)
- Executor docs: https://executor.sh/docs/build/accounts , https://executor.sh/docs/concepts/providers-and-accounts , https://executor.sh/docs/mcp/scoped-connections , https://executor.sh/docs/apps/source-and-git , https://executor.sh/docs/apps/versions
- Executor source: https://github.com/UsefulSoftwareCo/executor (MIT)
- Credentials: Dokploy base URLs and logical account labels still needed from user; API keys must be entered through the Executor dashboard.
