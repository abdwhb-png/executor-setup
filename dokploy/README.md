# Dokploy

Gestion de Dokploy par son API REST, dans une seule app Executor. Plusieurs instances peuvent être liées comme comptes distincts ; un appel choisit l'instance avec `accountId`.

## Interface

OpenAPI : copie épinglée de `https://docs.dokploy.com/openapi.json` dans `openapi.json` (604 chemins et opérations, sha256 `6f6d5b191802c3803ca80b578ee7864c5b43b814a8b7dba6dfae26bd1de2a7b9`). Le document est compilé une fois sans identifiants. Chaque compte fournit son origine HTTPS et sa clé ; l'app appelle `<origine>/api/<opération>`.

## Authentification

Dans Dokploy, ouvrir `/dashboard/settings/profile`, section **API/CLI Keys**, puis **Generate New Key**. Dans Executor, connecter un compte avec :

- `baseUrl` : URL HTTPS de l'instance, par exemple `https://dokploy.yourdevlab.tech`, sans `/api` ;
- `apiKey` : clé générée, stockée comme secret dans Executor.

La clé est placée dans l'en-tête `x-api-key`. Le fournisseur n'autorise son envoi qu'aux hôtes `*.yourdevlab.tech` (un niveau de sous-domaine). Les instances sur d'autres domaines exigent d'ajouter ces hôtes puis de reconnecter les comptes concernés.

Le contrôle de santé appelle `GET /project.all` avec la clé du compte. Un utilisateur Dokploy doit avoir l'autorisation de générer des clés API ; l'administrateur peut la lui accorder.

## Icônes

`icon.ts` contient deux icônes générées depuis les SVG officiels du dépôt Dokploy (`apps/dokploy/public/icon-dark.svg` et `icon-light.svg`, branche `canary`), avec les thèmes clair et sombre.

## Limites

- Le document est épinglé : une évolution de l'API Dokploy nécessite de télécharger une nouvelle copie, de revérifier son empreinte et de redéployer l'app.
- Toutes les mutations demandent une approbation, conformément aux autres apps OpenAPI de cette instance.
- Le serveur MCP Dokploy n'est pas utilisé : il lit `DOKPLOY_URL` et `DOKPLOY_API_KEY` au démarrage et ne sert qu'un compte par processus.
