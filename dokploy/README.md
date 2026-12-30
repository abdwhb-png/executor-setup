# Dokploy

Gestion de Dokploy par son API REST, dans une seule app Executor. Plusieurs instances peuvent être liées comme comptes distincts ; un appel choisit l'instance avec `accountId`.

## Interface

OpenAPI : copie épinglée de `https://docs.dokploy.com/openapi.json` dans `openapi.json` (604 chemins et opérations, sha256 `6f6d5b191802c3803ca80b578ee7864c5b43b814a8b7dba6dfae26bd1de2a7b9`). Le document est compilé une fois sans identifiants. Chaque compte fournit son origine HTTPS et sa clé ; l'app appelle `<origine>/api/<opération>`.

## Authentification

Dans Dokploy, ouvrir `/dashboard/settings/profile`, section **API/CLI Keys**, puis **Generate New Key**. Dans Executor, connecter un compte avec :

- `baseUrl` : URL HTTPS de l'instance, par exemple `https://dokploy.yourdevlab.tech`, sans `/api` ;
- `apiKey` : clé générée, stockée comme secret dans Executor.

La clé est placée dans l'en-tête `x-api-key`. Le fournisseur n'autorise son envoi qu'aux hôtes `*.yourdevlab.tech` (un niveau de sous-domaine) et `dkadmin.wmessenger.tech` (hôte exact). Une instance sur un autre domaine exige d'ajouter cet hôte dans `index.ts`, de redéployer, puis de reconnecter les comptes existants qui doivent l'utiliser ; un nouveau compte connecté après le déploiement reçoit la liste à jour.

Le contrôle de santé appelle `GET /project.all` avec la clé du compte. Un utilisateur Dokploy doit avoir l'autorisation de générer des clés API ; l'administrateur peut la lui accorder.

## Icônes

`icon.ts` contient deux icônes générées depuis les SVG officiels du dépôt Dokploy (`apps/dokploy/public/icon-dark.svg` et `icon-light.svg`, branche `canary`), avec les thèmes clair et sombre.

## Limites

- Le document est épinglé : une évolution de l'API Dokploy nécessite de télécharger une nouvelle copie, de revérifier son empreinte et de redéployer l'app.
- Toutes les mutations demandent une approbation, conformément aux autres apps OpenAPI de cette instance.
- Le serveur MCP Dokploy n'est pas utilisé : il lit `DOKPLOY_URL` et `DOKPLOY_API_KEY` au démarrage et ne sert qu'un compte par processus.

## Déploiement dans cette instance

Une app unique `dokploy` expose l'API REST de Dokploy dans Executor, sans service Compose, binaire hôte ou `npx`. Source locale dans `dokploy/`, spec OpenAPI épinglée par `sha256:6f6d5b191802c3803ca80b578ee7864c5b43b814a8b7dba6dfae26bd1de2a7b9`, framework `apps@0.0.1-beta.155`. Le fournisseur n'envoie la clé `x-api-key` qu'aux hôtes `*.yourdevlab.tech` et `dkadmin.wmessenger.tech` ; `baseUrl` est saisi par compte et `allowedOrigin` en est dérivé.

App créée le 18 décembre 2026 : `app_a496c20f-ee3a-4cd9-adac-9bb10db1bd51`, version active `dpl_f5f03f63-a17f-4e5c-aca1-f131ecc7ef2a` (ajout de `dkadmin.wmessenger.tech` le 30 décembre 2026) (plusieurs versions intermédiaires ont servi à ajouter puis corriger les icônes officielles Dokploy, issues de `apps/dokploy/public/icon-dark.svg` et `icon-light.svg` du dépôt `Dokploy/dokploy` : icône blanche pour le thème sombre, icône noire pour le thème clair). Les redéploiements n'ont nécessité aucune reconnexion de compte. Compte connecté le 18 décembre 2026 (`acc_a2644439-56e1-4597-9521-b55d16faa26f`, libellé `Falla-Cash-livraison`) : état `saved`, contrôle de santé `healthy` exécuté automatiquement après l'enregistrement, trois secondes après la création du compte. Ce contrôle remplace le bouton Validate pré-enregistrement : le `health` du fournisseur s'exécute sur un compte enregistré, car le secret n'existe comme handle qu'à ce moment.

Vérifications réellement exécutées : `tools.executor.search({ namespace: "dokploy" })` retourne 604 outils dont `tools.dokploy.project.projectAll`, tous avec `accountId` ; l'appel réel de `projectAll` avec ce compte retourne un projet (`FallaCash`). Le détail du design, les étapes et les critères d'acceptation sont dans `.agents/artifacts/dokploy-multi-account/05-implementation-plan.md`. Les mutations n'ont pas été exécutées ; leur approbation n'a pas été vérifiée en conditions réelles. Le 30 décembre 2026, `dkadmin.wmessenger.tech` a été ajouté à `hosts` et l'app redéployée sans reconnexion du compte existant ; le contrôle de santé de ce compte est resté `healthy` (`current: true`) et `projectAll` renvoie toujours `FallaCash`. Le second compte n'était pas encore connecté au moment de cette note.
