## Mise à jour du 17 octobre 2026

Executor a été mis à jour de `2.0.0-beta.15` vers `2.0.0-beta.24`, après vérification de la version dans les publications officielles et de l'empreinte dans GHCR. La nouvelle image est figée sur `sha256:39d8ce360adf86df46e953f43551dad4440d04d7246d30fc7b0d6f3f5cfed3f7`. Seule la référence d'image du service Executor a changé dans Compose.

Avant le premier démarrage de la nouvelle version, Executor a été arrêté et son volume complet a été sauvegardé dans un répertoire de sauvegarde privé. Le dossier contient aussi l'ancien Compose, l'ancien README et un manifeste de contrôle. L'archive a été relue avec succès et contient les deux clés. Ce dossier est privé et l'archive est en mode `0600` : elle contient des données et des secrets à protéger.

Le conteneur utilise toujours `executor-local-data` sur `/app/data`, le port reste lié à `127.0.0.1:4400` et les deux clés sont identiques à celles de la sauvegarde. Le conteneur est `healthy`, `/health` retourne `{"status":"ok"}` depuis WSL et Windows, l'interface de connexion répond et MCP refuse toujours une initialisation sans authentification avec HTTP 401. Le journal initial ne contient aucune ligne d'erreur. Le conteneur YouTube n'a pas été recréé.

Les connexions OAuth et les appels aux outils des apps n'ont pas été retestés après cette mise à jour. La migration entre ces versions inclut des changements dans le modèle de comptes et la suppression des profils. Pour revenir à l'ancienne version, restaurer la sauvegarde complète d'avant mise à jour dans un volume distinct et utiliser l'ancien Compose en adaptant son nom de volume. Ne pas simplement démarrer l'ancienne image sur la base déjà migrée.
