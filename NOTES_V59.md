# v59 — finitions graphiques
- Ombres au sol sous le ballon de basket, le palet de la grenouille (se pose sur le meuble) et les 12 quilles + le bâton du Mölkky : classe BodyShadow (scripts/body_shadow.gd). Les autres jeux en avaient déjà.
- Anticrénelage 3D passé de 2x à 4x (project.godot, msaa_3d=2).
- Sauvegardes : les 37 écritures ignorées passent par VisualStyle.write_cfg, qui signale l'échec.
- Contrôle tools/check_v59.gd dans le CI.
