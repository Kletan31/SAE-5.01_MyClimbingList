# Données actuelles des cartes 2D

Ce dossier est une copie documentaire et temporaire des ressources utilisées par la carte 2D actuelle. Il est destiné à faciliter un POC Flutter avant le branchement de l'API REST Symfony.

## Contenu

- `maps/*.svg` : copies exactes des plans présents dans `app/src/applications/core/static/core/media/map/`.
- `map_manifest.json` : inventaire des salles, identifiants racine, dimensions et groupes interactifs.
- `zone_coordinates.json` : coordonnées des cercles interactifs extraites des SVG, dans le repère du `viewBox`.
- `svg-style-reference.css` : copie des classes CSS utilisées par les SVG.
- `data-limitations.md` : distinction entre données statiques disponibles ici et données métier à récupérer via l'API.

## Correspondance actuelle

```text
map id 3   -> maps/3.svg   -> montaudran
map id 4   -> maps/4.svg   -> albi
map id 5   -> maps/5.svg   -> grabels
map id 7   -> maps/7.svg   -> saintMartin
map id 9   -> maps/9.svg   -> odysseum
map id 10  -> maps/10.svg  -> nom défini dans le SVG
map id 12  -> maps/12.svg  -> nom défini dans le SVG
map id 14  -> maps/14.svg  -> metz
map id 15  -> maps/15.svg  -> nom défini dans le SVG
map id 18  -> maps/18.svg  -> portet
map id 19  -> maps/19.svg  -> loisirama
map id 20  -> maps/20.svg  -> landes
map id 100 -> maps/100.svg -> lisboa
```

Les noms doivent être relus dans `map_manifest.json` plutôt que déduits du nom de fichier.

## Convention d'intégration Flutter

Les coordonnées `cx` et `cy` sont exprimées dans le repère SVG. Le POC doit utiliser le même canvas logique que le `viewBox` puis superposer les zones Flutter. Les groupes `R...` représentent les voies et les groupes `S...` représentent les blocs.

Les SVG ne contiennent pas la liste des ouvertures, les cotations, les couleurs métier ni les statuts utilisateur. Ces informations doivent être fournies par un repository local temporaire ou par l'API Symfony.

## Provenance

Source : `app/src/applications/core/static/core/media/map/`, `app/src/applications/core/static/core/css/guidebook/svg.css`.

Les copies ont été générées pour la documentation du portage et ne remplacent pas les ressources originales de l'application.
