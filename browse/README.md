## Browse

Le service Compose `browse` regroupe le relay browse 0.5.2, le serveur MCP stdio `browse mcp --tools execute` et `supergateway@4.1.0` dans un seul conteneur, sur le même modèle que Hugeicons. Executor l'atteint par `http://browse:8000/mcp` sur le réseau Docker du projet ; cette origine est ajoutée à `EXECUTOR_URL_ALLOW_HTTP_ORIGINS`. L'application MCP `Browse` a été importée via `apps.importCustom`. Aucun agent n'a de configuration MCP locale pour browse : les outils sont `tools.browse.status`, `tools.browse.tabs` et `tools.browse.execute`. Le choix `--tools execute` est explicite car le défaut du binaire dépend de l'environnement détecté.

Le pont fonctionne sans session persistante. Le relay écoute sur `0.0.0.0:19988` dans le conteneur (`browse set hostname 0.0.0.0`) et le port est publié sur `127.0.0.1:19988` de l’hôte. `OPENCODE_BROWSER_PORT` évite les ports de repli. Les répertoires XDG sont des volumes nommés qui conservent la configuration et les appairages. La cible Docker `browse` utilise le workspace Browse et installe le binaire Browse vérifié dans une étape distincte.

Appairage : installer l'extension Chrome une fois par profil, puis exécuter `docker compose exec browse browse pair`, saisir `localhost:19988` comme adresse du relay et le code affiché dans les options de l'extension. `browse pair --list` et `browse pair --revoke <cible>` gèrent les profils. browse ne chiffre pas cette liaison : rester sur localhost ou Tailscale. Si le binaire hôte `~/.local/bin/browse` est encore installé, l'arrêter avant de démarrer le conteneur pour libérer le port 19988.

Vérification réalisée le 29 novembre 2026 : conteneur `healthy`, `/health` répond 200 via le réseau Compose, `apps.importCustom` a créé l'application. `tools.browse.status` appelé depuis Executor confirme `connected: true`, un navigateur appairé en version 0.1.5 avec un protocole compatible, et `tools.browse.tabs` répond sans onglet ouvert. Les mises à jour successives sont consignées dans [docs/updates/](../docs/updates/), jusqu'à la version courante 0.5.2.

Voir aussi [PROCEDURE.md](PROCEDURE.md) pour la procédure de build et d'appairage.
