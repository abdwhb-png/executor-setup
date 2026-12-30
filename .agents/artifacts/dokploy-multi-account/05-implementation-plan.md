---
date: 2026-12-18
type: implementation-plan
topic: "Intégration de Dokploy comme app Executor multi-comptes"
status: "design accepted; source files prepared; not created or deployed in Executor"
repos:
  - identifier: "shared-services/executor (checkout local)"
    path: "/home/abdwhb/engineering/shared-services/executor"
flow: design-discussion
---

# Plan d'implémentation : app Executor `dokploy`

## Objectif et périmètre

Créer **une seule app Executor** qui expose l'API REST de Dokploy à plusieurs comptes/instances, sans conteneur supplémentaire, sans binaire hôte, sans `npx`, sans modification de `compose.yaml`. Les identifiants sont connectés dans le tableau de bord Executor, jamais écrits dans le chat ou le dépôt. Le succès est prouvé par un appel réel en lecture, pas seulement par un déploiement qui compile.

Hors périmètre : un service Compose par compte, une configuration MCP par agent, un fork du serveur MCP Dokploy, la création de clés API via l'API, et toute mutation réelle sur une instance Dokploy pendant la validation.

## Décision acceptée et fondement

Le fonctionnement retenu est une copie du motif déjà en production sur cette instance : `langfuse` et `tailscale` utilisent `provider.many()` + `accountRouter` + `liveOpenapiRouter`. Pour Dokploy :

- portée des comptes : **`user`** (`user.accounts.dokploy = provider.many()`) ;
- surface d'outils : **routeur OpenAPI complet** (604 opérations), sans `renameTools` au départ ;
- document : **`openapi.json` embarqué et épinglé**, comme `langfuse` ;
- approbations : **toutes les mutations**, comme `langfuse` et `tailscale` ;
- framework : **`apps@0.0.1-beta.155`**, version retournée par `tools.executor.framework.release` au 18 décembre 2026. `langfuse` est encore sur `0.0.1-beta.140`, mais le contrat de création exige la version exacte retournée par l'hôte ;
- topologie : instances **HTTPS sur domaine public**. Un identifiant placé ne part qu'en HTTPS ; un domaine oublié dans `hosts` empêchera la connexion du compte concerné.

Preuves vérifiées avant ce plan : contrats du framework à `.155` (digest `133ea5cbcd03dabcbe271f9228933dd7fdd63dc529efdd5b0c6afc22902b1b1f`, y compris la forme de `ProviderOptions.hosts` : hôte exact, `host:port` ou `*.domaine` sur un niveau), source réelle de `langfuse`/`tailscale`, OpenAPI Dokploy au 18 décembre (604 chemins et opérations, 1 828 347 octets, sha256 `6f6d5b191802c3803ca80b578ee7864c5b43b814a8b7dba6dfae26bd1de2a7b9`, schéma `x-api-key` sur toutes les opérations, `GET /project.all` = `project-all`), code de `Dokploy/mcp` au commit `9a1381a` (configuration `DOKPLOY_URL`/`DOKPLOY_API_KEY` au démarrage, un seul client Axios avec un seul `x-api-key`, `setAuthToken` inutilisé hors tests), doc API officielle et registre npm (`@dokploy/mcp@0.30.7`, Apache-2.0).

Le serveur MCP n'est pas retenu parce qu'il est mono-compte par construction : un processus = une URL + une clé. Le choix retenu n'est donc pas une solution « différente des autres apps » : c'est exactement le même motif, avec un autre fournisseur et un autre document OpenAPI.

## Fichiers à créer

La source de référence est `langfuse`, lue via `tools.executor.appManagement.sourceDisplay`. Aucun fichier `provider.ts` n'est ajouté : le fournisseur est déclaré dans `index.ts`, comme dans `langfuse`.

```text
dokploy/
├── package.json     # name @executor.sh/dokploy, dependencies.apps = 0.0.1-beta.155
├── README.md        # origine de la spec, auth, lacunes, procédure de vérification
├── index.ts         # defineProvider + defineApp + accountRouter + withApprovals
├── openapi.ts       # options liveOpenapiRouter dérivées du champ baseUrl du compte
└── openapi.json     # copie épinglée de https://docs.dokploy.com/openapi.json
```

Écarts précis par rapport à `langfuse` :

- `provider.ts` : inexistant ; `defineProvider` reste dans `index.ts`.
- `provider.name` = `Dokploy`, `hosts` = liste des domaines HTTPS des instances.
- `auth.apiKey` = `secrets({ label, fields: object({ baseUrl: plain(string({minLength:1})), apiKey: string({minLength:1}) }), request: ({ apiKey }) => header("x-api-key", apiKey) })`. Le champ `baseUrl` est une URL HTTPS sans `/api` ; la clé est secrète.
- `health` : `GET <origin>/api/project.all` avec `account.headers()` et `Accept: application/json` ; échec 401 classé `unauthorized`, autres échecs `unavailable`.
- `openapi.ts` : `source: { document }`, `allowedOrigin` = origine du compte, `baseUrl` = `<origine>/api`, `securitySchemes: { "x-api-key": { type: "apiKey", in: "header", name: "x-api-key" } }`, `methods: { apiKey: [{ scheme: "x-api-key", field: "apiKey", part: "value", prefix: "" }] }`, `oauth: []`. Ne déclarer que le schéma réellement utilisé par les opérations.
- `index.ts` : `user.accounts.dokploy = dokploy.many()`, `user?.accounts.dokploy ?? []`, `withApprovals(..., tool => tool.kind === "mutation" ? always() : undefined)` à l'intérieur du callback `accountRouter`, puis `router(await accountRouter(...), { title, description })`.
- `icon.ts` ajouté après la première vérification, à la demande de l'utilisateur : deux icônes générées depuis les SVG officiels `apps/dokploy/public/icon-dark.svg` et `icon-light.svg` du dépôt `Dokploy/dokploy` (branche `canary`), encodées en data URL avec thèmes clair et sombre, comme dans l'app `tailscale`. La première attribution des thèmes était inversée (icône noire en thème sombre), illisible ; elle a été corrigée. La version active finale est `dpl_baf7e758-aa1c-47c5-81b1-73fc93fad30e`, avec icône blanche pour `theme: "dark"` et icône noire pour `theme: "light"`. Aucun redéploiement n'a nécessité de reconnexion de compte.

## Donnée à fournir avant la connexion d'un compte

La liste des **domaines HTTPS** des instances Dokploy à couvrir, pour la propriété `hosts`. Ce n'est pas un catalogue prédéfini : ce sont tes propres domaines, et le document OpenAPI de Dokploy ne contient qu'un serveur fictif `https://your-dokploy-instance.com/api`. Le framework `.155` accepte des entrées exactes (`api.example.com`, `api.example.com:8443`) ou un joker `*.example.com` couvrant un niveau de sous-domaine, ce qui permet d'éviter d'énumérer chaque instance si elles partagent un domaine.

Domaine fourni le 18 décembre 2026 : `yourdevlab.tech`. Les fichiers préparés utilisent `hosts: ["*.yourdevlab.tech"]`, qui couvre un niveau de sous-domaine. Si certaines instances sont plus profondes, par exemple `eu.dokploy.yourdevlab.tech`, il faudra `*.dokploy.yourdevlab.tech` ou une liste d'hôtes exacts.

Cette liste n'est **pas nécessaire pour écrire le code** : on peut partir d'une liste provisoire, puis la corriger et redéployer tant qu'aucun compte n'est lié, sans coût. Après connexion, le contrat documenté du framework est précis : changer `hosts` ne change pas l'identité du fournisseur, mais un compte déjà lié n'envoie ses identifiants qu'aux hôtes enregistrés au moment de sa connexion ; seul le compte concerné doit alors être reconnecté. Les API keys, elles, sont saisies dans le tableau de bord et ne transitent jamais par ce dépôt ni par le chat.

## Étapes d'implémentation

1. **Épingler la spec.** Télécharger `https://docs.dokploy.com/openapi.json` dans `dokploy/openapi.json` ; vérifier 604 chemins, 604 opérations, schéma `x-api-key` unique et sha256 `6f6d5b19…b7dba6dfae26bd1de2a7b9`. Si le hash diffère, arrêter et réanalyser avant de continuer.

2. **Écrire les fichiers source** dans le dépôt conformément à la section précédente. Ne pas installer de dépendance localement : le paquet `apps` est fourni par l'hôte Executor au moment de la compilation.

3. **Créer l'app** avec `tools.executor.appManagement.create` (`name`, tableau `files` contenant au moins `index.ts` et `package.json`). Enregistrer l'`app` ID retourné. Porte de validation : création réussie et `appManagement.list` contient une app `dokploy`.

4. **Déployer** avec `tools.executor.appManagement.deploy` sur cet ID, avec le jeu complet de fichiers. Porte de validation : déploiement actif sans erreur de compilation, version immuable créée.

5. **Vérifier la découverte après connexion d'un compte, pas avant.** Le contrat documenté de `accountRouter` est qu'une sélection vide n'expose aucune opération : `tools.executor.search({ namespace: "dokploy" })` renvoie donc zéro outil tant qu'aucun compte n'est lié. Ce n'est pas un défaut. La vérification réelle se fait après la connexion du premier compte : outils générés présents, outil de `GET /project.all` présent, entrée acceptant `accountId`, et mutations annotées comme nécessitant une approbation.

6. **Falsification avant connexion.** Aucun compte n'étant encore lié, faire des mutations temporaires du code, déployer à chaque fois, observer l'échec attendu, puis restaurer : (a) retirer `account` des options du routeur → l'appel ne peut plus porter l'identifiant ; (b) remplacer `baseUrl` par une autre origine non autorisée → l'opération est écartée par `allowedOrigin` ; (c) retirer `request` du secret → la place `x-api-key` n'est plus autorisée. Ne pas multiplier les mutations qui cassent la même branche ; 3 suffisent. Restaurer le code final après chaque essai et confirmer que la découverte redevient verte.

7. **Connecter le premier compte** depuis le tableau de bord : domaine `https://…` et clé API générée dans `/dashboard/settings/profile` de Dokploy. Vérifier avec `tools.executor.appAccounts.userList` que `signIn.state` vaut `saved`, que le contrôle de santé est `healthy` et que `checkedAt` est récent. Un état `reconnect` ou un contrôle `unauthorized` doit arrêter la procédure.

8. **Appel réel en lecture.** Via `tools.executor.call`, appeler l'outil généré pour `project-all` avec `{ accountId, input: {} }`. Le résultat doit être une liste de projets cohérente avec l'instance. Appeler aussi avec un `accountId` inconnu et vérifier une erreur explicite, pas un silence.

9. **Multi-comptes.** Connecter un second compte sur un autre domaine, répéter l'appel avec chaque `accountId` et vérifier que le résultat correspond au compte sélectionné (projets distincts, ou à défaut compte correctement identifié dans le journal). Vérifier dans `tools.executor.toolCalls.list` que les deux appels sont enregistrés avec le bon compte.

10. **Mutation sans effet réel.** Ne pas exécuter une mutation destructive. Vérifier l'approbation via la description de l'outil/métadonnées de découverte ; si une démonstration est nécessaire, utiliser une opération sans effet sur l'instance et avec l'accord explicite de l'utilisateur.

11. **Documentation.** La fiche de l'app est `dokploy/README.md` : origine et hash de la spec, version du framework, ID de l'app, domaines autorisés, résultats des vérifications réellement exécutées, et procédure de retour arrière (redéployer les fichiers de la version précédente via `appManagement.deploy` ; aucun volume ni conteneur n'est concerné). Le `README.md` racine ne contient qu'une ligne de table avec un lien vers cette fiche ; les comptes rendus datés vont dans `docs/updates/`.

## Vérification et critères d'acceptation

Aucun test unitaire n'est ajouté : le comportement à prouver est l'intégration entre l'app, les comptes Executor et l'API Dokploy. Les contrôles sont exécutés au boundary MCP réel, avec de vrais collaborateurs et sans mock :

- découverte des outils et présence de `project-all` ;
- entrée `accountId` acceptée ;
- santé du compte après connexion ;
- appel `project-all` réussi avec le bon compte ;
- erreur explicite pour un `accountId` inconnu ;
- séparation des résultats entre deux comptes ;
- approbation requise sur les mutations ;
- trois mutations temporaires ayant chacune fait échouer le contrôle correspondant avant restauration.

Rapport final attendu : nombre de contrôles stables réussis, nombre total de la dernière exécution, et liste explicite de ce qui n'a pas été testé (notamment toute mutation réelle sur Dokploy). Un contrôle qui échoue puis passe sans modification du code est signalé comme instable, pas compté comme vert.

## Risques résiduels

- Un domaine HTTPS omis de `hosts` reste injoignable pour les outils ; un compte déjà lié devra être reconnecté pour utiliser le nouveau domaine. Tant qu'aucun compte n'est lié, l'ajout est gratuit.
- Une mise à jour de l'hôte Executor peut changer la version du framework ; revérifier `framework.release` et le digest de référence avant toute reconstruction de l'app.
- La spec embarquée fige les noms d'outils : une évolution de l'API Dokploy nécessite de télécharger une nouvelle spec, de revérifier son hash et de redéployer.
- Les clés API sont stockées par Executor ; leur rotation se fait dans Dokploy puis par reconnexion du compte concerné.
