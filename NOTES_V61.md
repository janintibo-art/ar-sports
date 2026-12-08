# v61 (0.61.0) — baby-foot allégé

- Les figurines, barres et la table du baby-foot sont fusionnées avec `tint=true` : les couleurs passent dans les sommets.
- `MeshMerge.quant` (0.3 pendant la fusion du baby-foot) regroupe les matériaux de rugosité/métal voisins.
- Mesure (panneau masqué) : 260 → 174 appels de dessin. Rendu identique à l'écran, rotation des barres inchangée.
- Nouveau contrôle CI : `tools/check_v61.gd`.
