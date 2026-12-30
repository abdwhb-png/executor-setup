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
