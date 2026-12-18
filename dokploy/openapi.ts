import type { OpenapiToolNamesOptions } from "apps/openapi";
import document from "./openapi.json" with { type: "json" };

/** Derive the account's origin; Dokploy serves its API under /api. */
export const instanceOrigin = (baseUrl: string): string => {
  let url: URL;
  try {
    url = new URL(baseUrl.trim());
  } catch {
    throw new Error(
      "Enter the full HTTPS URL of the Dokploy instance, for example https://dokploy.yourdevlab.tech",
    );
  }
  if (url.protocol !== "https:") {
    throw new Error("The Dokploy URL must use HTTPS.");
  }
  return url.origin;
};

export const dokployOptions = (baseUrl: string) =>
  ({
    source: { document: document as never },
    allowedOrigin: instanceOrigin(baseUrl),
    baseUrl: `${instanceOrigin(baseUrl)}/api`,
    securitySchemes: {
      "x-api-key": { type: "apiKey", in: "header", name: "x-api-key" },
    },
    methods: {
      apiKey: [
        {
          scheme: "x-api-key",
          field: "apiKey",
          part: "value",
          prefix: "",
        },
      ],
    },
    oauth: [],
  }) satisfies OpenapiToolNamesOptions;
