# Executor local

Installation indépendante dans Docker. Compose publie Executor sur `127.0.0.1:4400` et un accès privé via Tailscale Serve est possible. L'image officielle Executor 2.0.0-beta.79 est figée par son empreinte SHA-256. Les statistiques anonymes sont désactivées.

## Accès et première configuration

Ouvrir http://localhost:4400 et terminer la création du compte propriétaire dans le navigateur. Saisir les mots de passe et les clés uniquement dans l'interface prévue à cet effet, jamais dans le chat ou dans ce dossier.

L'endpoint MCP est http://localhost:4400/mcp. Les connexions aux agents se configurent depuis l'interface après la création du compte. La simple présence de l'endpoint ne prouve pas qu'un agent est authentifié ou qu'un outil fonctionne.

## YouTube Transcript

L'application `youtube-transcript` est importée dans l'organisation `executor`. Elle utilise `http://youtube-transcript:8000/mcp` sur le réseau Docker de ce projet. Le conteneur YouTube ne publie aucun port sur l'hôte et ne demande aucune clé API. Il réutilise le serveur `jkawamoto/mcp-youtube-transcript` de l'image du catalogue Docker MCP, figée par son empreinte. Le lancement Python configure uniquement le transport HTTP du serveur existant.

Les outils disponibles sont `get_transcript`, `get_timed_transcript`, `get_available_languages` et `get_video_info`. Les appels se font par l'endpoint authentifié d'Executor.

Deux réglages ont été autorisés pour cette connexion : `EXECUTOR_URL_ALLOW_HTTP_ORIGINS` autorise l'origine exacte du conteneur et `EXECUTOR_APPS_ALLOW_PRIVATE_FETCH=true` permet aux applications d'atteindre le réseau privé. Ce second réglage concerne toutes les applications de cette instance. Tenir compte de cet accès lors de l'ajout d'autres applications. Aucun tunnel public n'est configuré.

Source amont de l'image : https://github.com/jkawamoto/mcp-youtube-transcript/tree/0a42884fc8e5eb03dd331b6519411849bcd26a95

## Gestion

Exécuter ces commandes depuis ce dossier :

```sh
docker compose build browse hugeicons
docker compose up -d --pull never
docker compose ps
docker compose stop
docker compose start
```

Le conteneur redémarre avec Docker sauf s'il a été arrêté explicitement. La disponibilité après un redémarrage complet de Windows ou WSL dépend aussi du démarrage de Docker. Compose publie uniquement sur l’interface locale.

## Données et mises à jour

Le volume Docker `executor-local-data`, monté sur `/app/data`, contient la base de données, les applications et les clés de session et de chiffrement. Les clés sont générées par Executor au premier démarrage. Sauvegarder le volume complet, conteneur arrêté, dans un emplacement privé. Une copie de la base sans les clés ne suffit pas à restaurer les identifiants.

Ne pas exécuter `docker compose down -v`, qui supprimerait le volume. Avant une mise à jour, arrêter le conteneur et sauvegarder le volume, vérifier la nouvelle image officielle, puis remplacer la version et l'empreinte ensemble dans `compose.yaml`.

Documentation officielle : https://executor.sh/docs/run/self-host

## Vérification de l'installation du 11 octobre 2026

La configuration Compose est valide, le conteneur est `healthy`, l'interface répond en HTTP 200 et `/health` retourne `{"status":"ok"}` depuis WSL et Windows. Le navigateur affiche le formulaire `Set up Executor` sans erreur JavaScript. L'endpoint MCP refuse un appel `initialize` sans authentification avec HTTP 401.

Le compte propriétaire a été créé par l'utilisateur. Une autorisation OAuth temporaire a permis de vérifier `initialize`, `tools/list`, l'importation et la recherche des quatre outils YouTube. L'appel `get_transcript` à travers Executor a récupéré 18 430 caractères pour `https://www.youtube.com/watch?v=aircAruvnKk`. Un premier essai sur une autre vidéo a retourné une erreur « vidéo indisponible ». Cette vérification ne garantit pas l'accès à toutes les vidéos, ni le fonctionnement des trois autres outils sur une vidéo réelle.

Après le changement réseau autorisé et la recréation du conteneur Executor, `/health` répond correctement et le conteneur est `healthy`. Le jeton OAuth temporaire n'est pas conservé dans ce dossier. La récupération après un redémarrage complet de Windows ou WSL n'a pas été testée.

Le téléchargement de l'image a réussi avec une configuration Docker temporaire sans identifiants : l'authentification GHCR existante renvoyait HTTP 403, tandis que l'accès anonyme au même registre fonctionnait. Les identifiants Docker existants n'ont pas été modifiés.

## Mise à jour du 17 octobre 2026

Executor a été mis à jour de `2.0.0-beta.15` vers `2.0.0-beta.24`, après vérification de la version dans les publications officielles et de l'empreinte dans GHCR. La nouvelle image est figée sur `sha256:39d8ce360adf86df46e953f43551dad4440d04d7246d30fc7b0d6f3f5cfed3f7`. Seule la référence d'image du service Executor a changé dans Compose.

Avant le premier démarrage de la nouvelle version, Executor a été arrêté et son volume complet a été sauvegardé dans un répertoire de sauvegarde privé. Le dossier contient aussi l'ancien Compose, l'ancien README et un manifeste de contrôle. L'archive a été relue avec succès et contient les deux clés. Ce dossier est privé et l'archive est en mode `0600` : elle contient des données et des secrets à protéger.

Le conteneur utilise toujours `executor-local-data` sur `/app/data`, le port reste lié à `127.0.0.1:4400` et les deux clés sont identiques à celles de la sauvegarde. Le conteneur est `healthy`, `/health` retourne `{"status":"ok"}` depuis WSL et Windows, l'interface de connexion répond et MCP refuse toujours une initialisation sans authentification avec HTTP 401. Le journal initial ne contient aucune ligne d'erreur. Le conteneur YouTube n'a pas été recréé.

Les connexions OAuth et les appels aux outils des apps n'ont pas été retestés après cette mise à jour. La migration entre ces versions inclut des changements dans le modèle de comptes et la suppression des profils. Pour revenir à l'ancienne version, restaurer la sauvegarde complète d'avant mise à jour dans un volume distinct et utiliser l'ancien Compose en adaptant son nom de volume. Ne pas simplement démarrer l'ancienne image sur la base déjà migrée.


## Dépendances des services MCP Node

Browse et Hugeicons déclarent leurs dépendances dans leurs workspaces npm. Le `package.json` racine fixe la version commune de Supergateway et les overrides de sécurité, et `package-lock.json` verrouille la résolution. Le Dockerfile installe les dépendances du workspace ciblé avec Socket Firewall. Le fichier `.npmrc` impose sept jours d’ancienneté, désactive les scripts d’installation et interdit les dépendances Git.

Pour ajouter un MCP Node, déclare ses dépendances dans son workspace et régénère le lockfile racine avec `sfw npm install --package-lock-only`. Ajoute une cible Docker pour ce service en réutilisant l’étape `workspace-dependencies`. Ajoute Supergateway aux dépendances du workspace si le serveur doit être exposé en HTTP à partir de stdio.

## Hugeicons

L'application `hugeicons` utilise le serveur officiel `@hugeicons/mcp-server@0.2.2` à travers Supergateway. Le service Compose `hugeicons` expose `http://hugeicons:8000/mcp` uniquement sur le réseau Docker du projet, sans port publié sur l'hôte. Executor autorise cette origine HTTP précise. Le conteneur est non privilégié, sans capacités Linux, avec un système de fichiers en lecture seule. Le runtime Node est figé par empreinte dans le Dockerfile.

Le transport HTTP fonctionne sans session persistante. Chaque requête démarre un serveur Hugeicons, puis le termine après la réponse. Le processus de passerelle reste partagé. Les agents accèdent aux cinq outils avec le namespace `tools.hugeicons` dans Executor.

L’image embarque les dépendances de Hugeicons. Construis-la depuis la racine du dépôt lors d’une installation ou d’une restauration.

```sh
docker compose build hugeicons
docker compose up -d --no-deps hugeicons
```

Pour recréer l'intégration après une restauration qui ne contient pas l'application, importer une application MCP nommée `Hugeicons` avec l'URL `http://hugeicons:8000/mcp` dans l'organisation `executor`, via l'interface ou l'outil de gestion `apps.importCustom`. Ne pas l'importer à nouveau si elle existe déjà. L'authentification OAuth des clients vers Executor reste obligatoire.

Vérification réalisée : liste des cinq outils via Executor, appel réel `search_icons` avec la recherche `home`, puis absence de processus serveur enfant après la réponse. L'audit npm de cette installation ne signale aucune vulnérabilité connue. La passerelle consommait environ 66 Mio au repos lors de cette vérification. Cette mesure n'inclut pas le processus Executor déjà existant.

## Browse

Le service Compose `browse` regroupe le relay browse 0.1.5, le serveur MCP stdio `browse mcp` et `supergateway@4.1.0` dans un seul conteneur, sur le même modèle que Hugeicons. Executor l'atteint par `http://browse:8000/mcp` sur le réseau Docker du projet ; cette origine est ajoutée à `EXECUTOR_URL_ALLOW_HTTP_ORIGINS`. L'application MCP `Browse` a été importée via `apps.importCustom`. Aucun agent n'a de configuration MCP locale pour browse : les outils sont `tools.browse.status`, `tools.browse.tabs` et `tools.browse.execute`.

Le pont fonctionne sans session persistante. Le relay écoute sur `0.0.0.0:19988` dans le conteneur (`browse set hostname 0.0.0.0`) et le port est publié sur `127.0.0.1:19988` de l’hôte. `OPENCODE_BROWSER_PORT` évite les ports de repli. Les répertoires XDG sont des volumes nommés qui conservent la configuration et les appairages. La cible Docker `browse` utilise le workspace Browse et installe le binaire Browse vérifié dans une étape distincte.

Appairage : installer l'extension Chrome une fois par profil, puis exécuter `docker compose exec browse browse pair`, saisir `localhost:19988` comme adresse du relay et le code affiché dans les options de l'extension. `browse pair --list` et `browse pair --revoke <cible>` gèrent les profils. browse ne chiffre pas cette liaison : rester sur localhost ou Tailscale. Si le binaire hôte `~/.local/bin/browse` est encore installé, l'arrêter avant de démarrer le conteneur pour libérer le port 19988.

Vérification réalisée le 29 novembre 2026 : conteneur `healthy`, `/health` répond 200 via le réseau Compose, `apps.importCustom` a créé l'application. `tools.browse.status` appelé depuis Executor confirme `connected: true`, un navigateur appairé en version 0.1.5 avec un protocole compatible, et `tools.browse.tabs` répond sans onglet ouvert.

## Mise à jour du 29 novembre 2026

Executor est passé de `2.0.0-beta.24` à `2.0.0-beta.79`, image figée par `sha256:a985a591b8e29997a23b37136bcafa12b36ce3ebee5a012778e7e727864d19eb`. Avant la mise à jour, le volume complet a été sauvegardé à froid dans un répertoire de sauvegarde privé, avec le Compose précédent et un contrôle SHA-256. Le contenu de l’archive a été relu ; une restauration complète n’a pas été testée. Pour revenir en arrière, restaurer cette sauvegarde dans un volume distinct avec l’ancien Compose ; ne pas lancer l’ancienne image sur la base migrée.

Après la mise à jour, le conteneur était en état `healthy`, `/health` répondait et un appel Linear en lecture a réussi. Vérifie les connexions OAuth de ton instance avant de reprendre les appels qui en dépendent.

## Accès privé via Tailscale

Conserve `BETTER_AUTH_URL=http://localhost:4400` pour les clients locaux. Si Tailscale Serve tourne sur le même hôte, associe le chemin `/executor` à Executor sur un port HTTPS dédié. L’exemple utilise le port `4443`.

```sh
tailscale serve --bg --https=4443 --set-path=/executor http://127.0.0.1:4400
```

Remplace le nom d’hôte dans l’URL MCP `https://<hote>.<tailnet>.ts.net:4443/executor/mcp` par celui affiché par Serve. Pour limiter l’accès, configure un grant sur `tcp:4443` vers l’hôte Serve avec les appareils autorisés comme sources. Vérifie qu’aucun grant plus large n’autorise aussi ce port. Le grant couvre tout le port.

Utilise un jeton personnel comme Bearer dans le client MCP et conserve-le dans un stockage privé sur la machine cliente. L’URL simple accepte automatiquement les demandes d’approbation d’apps. Utilise `?elicitation_mode=model`, `native` ou `browser` si le client doit gérer les approbations. Les jetons personnels sont destinés au client MCP. La connexion OAuth du navigateur suit son propre parcours.

Depuis un appareil autorisé, vérifie que `/executor/health` répond avec HTTP 200, qu’une initialisation MCP anonyme reçoit HTTP 401 et qu’avec un jeton `initialize` puis `tools/list` réussissent. Vérifie la règle réseau avec un appareil exclu si possible. Pour retirer cette route, exécute `tailscale serve --https=4443 --set-path=/executor off`.
