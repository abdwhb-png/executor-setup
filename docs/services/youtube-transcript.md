## YouTube Transcript

L'application `youtube-transcript` est importée dans l'organisation `executor`. Elle utilise `http://youtube-transcript:8000/mcp` sur le réseau Docker de ce projet. Le conteneur YouTube ne publie aucun port sur l'hôte et ne demande aucune clé API. Il réutilise le serveur `jkawamoto/mcp-youtube-transcript` de l'image du catalogue Docker MCP, figée par son empreinte. Le lancement Python configure uniquement le transport HTTP du serveur existant.

Les outils disponibles sont `get_transcript`, `get_timed_transcript`, `get_available_languages` et `get_video_info`. Les appels se font par l'endpoint authentifié d'Executor.

Deux réglages ont été autorisés pour cette connexion : `EXECUTOR_URL_ALLOW_HTTP_ORIGINS` autorise l'origine exacte du conteneur et `EXECUTOR_APPS_ALLOW_PRIVATE_FETCH=true` permet aux applications d'atteindre le réseau privé. Ce second réglage concerne toutes les applications de cette instance. Tenir compte de cet accès lors de l'ajout d'autres applications. Aucun tunnel public n'est configuré.

Source amont de l'image : https://github.com/jkawamoto/mcp-youtube-transcript/tree/0a42884fc8e5eb03dd331b6519411849bcd26a95
