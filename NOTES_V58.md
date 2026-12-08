# v58 — workflow de construction
- Export en mode release (même clé de signature), avec repli automatique sur le mode debug si l'export release échoue. Le mode utilisé est indiqué dans les notes de la release.
- Publication non destructive : la release « latest » n'est plus supprimée ; l'APK est remplacé et l'étiquette déplacée. Le lien de téléchargement ne tombe plus en 404.
- Le workflow ne se relance plus quand seuls docs/, README, CONTEXTE, NOTES, ANALYSE ou FUNDING changent.
