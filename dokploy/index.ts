import {
  accountRouter,
  defineApp,
  defineProvider,
  header,
  object,
  plain,
  ProviderError,
  router,
  secrets,
  string,
  withApprovals,
} from "apps";
import { always } from "apps/operations/approval";
import { liveOpenapiRouter } from "apps/openapi";
import { icons } from "./icon.js";
import { dokployOptions, instanceOrigin } from "./openapi.js";

const dokploy = defineProvider({
  name: "Dokploy",
  hosts: ["*.yourdevlab.tech", "dkadmin.wmessenger.tech"],
  auth: {
    apiKey: secrets({
      label: "Clé API Dokploy",
      guide: `Dans Dokploy, ouvre /dashboard/settings/profile, section API/CLI Keys, puis Generate New Key. Saisis l'URL HTTPS de l'instance, par exemple https://dokploy.yourdevlab.tech, sans le suffixe /api. La clé est stockée dans Executor et n'apparaît pas dans le chat.`,
      fields: object({
        baseUrl: plain(string({ minLength: 1 })),
        apiKey: string({ minLength: 1 }),
      }),
      request: ({ apiKey }) => header("x-api-key", apiKey),
    }),
  },
  async health({ account, fetch, signal }) {
    const response = await fetch(
      `${instanceOrigin(account.fields.baseUrl)}/api/project.all`,
      {
        signal,
        headers: { ...account.headers(), Accept: "application/json" },
      },
    );
    if (!response.ok) {
      throw new ProviderError({
        reason:
          response.status === 401
            ? "unauthorized"
            : response.status === 403
              ? "rejected"
              : "unavailable",
        status: response.status,
        accountId: account.id,
      });
    }
    await response.arrayBuffer();
    return {};
  },
});

export default defineApp(
  { user: { accounts: { dokploy: dokploy.many() } }, icons },
  async ({ user, cache, fetch, signal }) => ({
    tools: router(
      await accountRouter(
        user?.accounts.dokploy ?? [],
        (account) =>
          withApprovals(
            liveOpenapiRouter({
              ...dokployOptions(account.fields.baseUrl),
              cache,
              fetch,
              signal,
              account,
            }),
            (tool) => (tool.kind === "mutation" ? always() : undefined),
          ),
        { signal },
      ),
      {
        title: "Dokploy",
        description:
          "Gérer les projets, applications, bases de données, déploiements, domaines et paramètres serveur Dokploy via l'API REST.",
        icons,
      },
    ),
  }),
);
