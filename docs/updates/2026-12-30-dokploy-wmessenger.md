# 30 décembre 2026 — ajout de l'hôte Dokploy `dkadmin.wmessenger.tech`

L'app Executor `dokploy` (`app_a496c20f-ee3a-4cd9-adac-9bb10db1bd51`) n'autorisait que `*.yourdevlab.tech` pour l'envoi de la clé `x-api-key`. Pour connecter une seconde instance sur `https://dkadmin.wmessenger.tech`, l'hôte exact a été ajouté à la déclaration `hosts` dans `dokploy/index.ts`, sans fichier JSON séparé ni changement de structure.

L'app a été redéployée avec le jeu complet de fichiers, y compris `icon.ts` et l'`index.ts` avec import des icônes, pour éviter la divergence observée avec la source de travail d'Executor. Nouvelle version active : `dpl_f5f03f63-a17f-4e5c-aca1-f131ecc7ef2a`. Le déploiement confirme `hosts: ["*.yourdevlab.tech", "dkadmin.wmessenger.tech"]`, les deux thèmes d'icônes (`dark`, `light`) et aucune reconnexion imposée.

Vérifications exécutées : `tools.executor.accounts.check` sur le compte existant `acc_a2644439-…` → `healthy`, `current: true` à `14:15:57` ; `tools.dokploy.project.projectAll` avec ce compte → toujours `FallaCash`. Un lien de connexion pour un second compte a été généré (`con_3dd517d1-…`, expiration `14:46:09` UTC) ; la saisie du `baseUrl` et de la clé API se fait uniquement dans le navigateur.

Décision conservée : avec deux domaines, `hosts` reste inline dans `index.ts` plutôt que dans un fichier JSON dédié. Si plusieurs autres domaines sont ajoutés par la suite, un `hosts.json` importé statiquement reste possible.

Non vérifié : la connexion du second compte et ses appels, qui dépendent de la saisie de la clé par l'utilisateur dans le lien de connexion.
