# Plans 2D des salles (POC)

Copies **exactes** de `docs/map_data/maps/*.svg` : c'est l'unique source des plans
dans l'application. Ne pas les retoucher à la main ; pour mettre à jour :

```bash
cp docs/map_data/maps/*.svg assets/plans/
```

Le champ `plan` d'une salle dans `assets/mock/data.json` donne le nom du fichier
(ex. `"plan": "3.svg"`). Le SVG brut est normalisé à l'exécution par
`lib/services/plan_svg_parser.dart` (classes CSS -> attributs, extraction des
zones `R<n>` / `S<n>`), ce qui permettra de servir les mêmes fichiers par l'API.
