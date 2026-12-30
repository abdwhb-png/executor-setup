## Vérification de l'installation du 11 octobre 2026

La configuration Compose est valide, le conteneur est `healthy`, l'interface répond en HTTP 200 et `/health` retourne `{"status":"ok"}` depuis WSL et Windows. Le navigateur affiche le formulaire `Set up Executor` sans erreur JavaScript. L'endpoint MCP refuse un appel `initialize` sans authentification avec HTTP 401.

Le compte propriétaire a été créé par l'utilisateur. Une autorisation OAuth temporaire a permis de vérifier `initialize`, `tools/list`, l'importation et la recherche des quatre outils YouTube. L'appel `get_transcript` à travers Executor a récupéré 18 430 caractères pour `https://www.youtube.com/watch?v=aircAruvnKk`. Un premier essai sur une autre vidéo a retourné une erreur « vidéo indisponible ». Cette vérification ne garantit pas l'accès à toutes les vidéos, ni le fonctionnement des trois autres outils sur une vidéo réelle.

Après le changement réseau autorisé et la recréation du conteneur Executor, `/health` répond correctement et le conteneur est `healthy`. Le jeton OAuth temporaire n'est pas conservé dans ce dossier. La récupération après un redémarrage complet de Windows ou WSL n'a pas été testée.

Le téléchargement de l'image a réussi avec une configuration Docker temporaire sans identifiants : l'authentification GHCR existante renvoyait HTTP 403, tandis que l'accès anonyme au même registre fonctionnait. Les identifiants Docker existants n'ont pas été modifiés.
