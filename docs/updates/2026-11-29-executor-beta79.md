## Mise à jour du 29 novembre 2026

Executor est passé de `2.0.0-beta.24` à `2.0.0-beta.79`, image figée par `sha256:a985a591b8e29997a23b37136bcafa12b36ce3ebee5a012778e7e727864d19eb`. Avant la mise à jour, le volume complet a été sauvegardé à froid dans un répertoire de sauvegarde privé, avec le Compose précédent et un contrôle SHA-256. Le contenu de l’archive a été relu ; une restauration complète n’a pas été testée. Pour revenir en arrière, restaurer cette sauvegarde dans un volume distinct avec l’ancien Compose ; ne pas lancer l’ancienne image sur la base migrée.

Après la mise à jour, le conteneur était en état `healthy`, `/health` répondait et un appel Linear en lecture a réussi. Vérifie les connexions OAuth de ton instance avant de reprendre les appels qui en dépendent.
