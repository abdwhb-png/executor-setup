# Executor local

Installation indépendante dans Docker. Compose publie Executor sur `127.0.0.1:4400` et un accès privé via Tailscale Serve est possible. L'image officielle Executor 2.0.0-beta.94 est figée par son empreinte SHA-256. Les statistiques anonymes sont désactivées.

## Accès et première configuration

Ouvrir http://localhost:4400 et terminer la création du compte propriétaire dans le navigateur. Saisir les mots de passe et les clés uniquement dans l'interface prévue à cet effet, jamais dans le chat ou dans ce dossier.

L'endpoint MCP est http://localhost:4400/mcp. Les connexions aux agents se configurent depuis l'interface après la création du compte. La simple présence de l'endpoint ne prouve pas qu'un agent est authentifié ou qu'un outil fonctionne.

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

## Dépendances des services MCP Node

Browse et Hugeicons déclarent leurs dépendances dans leurs workspaces npm. Le `package.json` racine fixe la version commune de Supergateway et les overrides de sécurité, et `package-lock.json` verrouille la résolution. Le Dockerfile installe les dépendances du workspace ciblé avec Socket Firewall. Le fichier `.npmrc` impose sept jours d’ancienneté, désactive les scripts d’installation et interdit les dépendances Git.

Pour ajouter un MCP Node, déclare ses dépendances dans son workspace et régénère le lockfile racine avec `sfw npm install --package-lock-only`. Ajoute une cible Docker pour ce service en réutilisant l’étape `workspace-dependencies`. Ajoute Supergateway aux dépendances du workspace si le serveur doit être exposé en HTTP à partir de stdio.

## Services installés

| Service | Rôle | Fiche |
| --- | --- | --- |
| YouTube Transcript | Transcript et métadonnées YouTube via le serveur MCP du catalogue | [docs/services/youtube-transcript.md](docs/services/youtube-transcript.md) |
| Hugeicons | Recherche d'icônes via le serveur officiel | [hugeicons/README.md](hugeicons/README.md) |
| Browse | Navigation via le relay et l'extension Chrome | [browse/README.md](browse/README.md) |
| Dokploy | API Dokploy multi-comptes dans une app Executor | [dokploy/README.md](dokploy/README.md) |

Les comptes rendus datés de vérification et de mise à jour sont dans [docs/updates/](docs/updates/).

## Accès privé via Tailscale

Conserve `BETTER_AUTH_URL=http://localhost:4400` pour les clients locaux. Si Tailscale Serve tourne sur le même hôte, associe le chemin `/executor` à Executor sur un port HTTPS dédié. L’exemple utilise le port `4443`.

```sh
tailscale serve --bg --https=4443 --set-path=/executor http://127.0.0.1:4400
```

Remplace le nom d’hôte dans l’URL MCP `https://<hote>.<tailnet>.ts.net:4443/executor/mcp` par celui affiché par Serve. Pour limiter l’accès, configure un grant sur `tcp:4443` vers l’hôte Serve avec les appareils autorisés comme sources. Vérifie qu’aucun grant plus large n’autorise aussi ce port. Le grant couvre tout le port.

Utilise un jeton personnel comme Bearer dans le client MCP et conserve-le dans un stockage privé sur la machine cliente. L’URL simple accepte automatiquement les demandes d’approbation d’apps. Utilise `?elicitation_mode=model`, `native` ou `browser` si le client doit gérer les approbations. Les jetons personnels sont destinés au client MCP. La connexion OAuth du navigateur suit son propre parcours.

Depuis un appareil autorisé, vérifie que `/executor/health` répond avec HTTP 200, qu’une initialisation MCP anonyme reçoit HTTP 401 et qu’avec un jeton `initialize` puis `tools/list` réussissent. Vérifie la règle réseau avec un appareil exclu si possible. Pour retirer cette route, exécute `tailscale serve --https=4443 --set-path=/executor off`.
