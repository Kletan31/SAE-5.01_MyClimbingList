# Limites des données cartographiques actuelles

## Disponible dans ce dossier

- le dessin vectoriel de chaque plan ;
- l'identifiant technique de la salle ;
- le `viewBox`, la largeur et la hauteur ;
- les groupes `voie` et `bloc` lorsqu'ils existent ;
- les groupes de zones `R...` et `S...` ;
- la position et le rayon des cercles interactifs ;
- les classes graphiques SVG/CSS.

## Non disponible dans les SVG

- les ouvertures affectées à chaque zone ;
- le nom métier de chaque relais ou secteur ;
- les cotations ;
- la couleur métier d'une voie ;
- les styles et profils ;
- les statuts utilisateur (projet, réussie, récente) ;
- les droits utilisateur ;
- l'historique des séances ;
- les versions de plan.

Ces données proviennent actuellement du rendu Django et de la base applicative. Dans le POC Flutter, créer quelques ouvertures locales explicitement associées à `R...` et `S...`. Dans la version finale, le backend Symfony doit renvoyer ces associations par API.

## Particularités connues

- `4.svg` possède l'identifiant racine `albi` et l'interface web contient une logique spécifique pour l'élément SVG `#etage`.
- Tous les SVG ne possèdent pas nécessairement les deux disciplines.
- Un groupe peut exister dans le SVG mais être masqué par l'application s'il ne possède aucune ouverture.
- Les noms de salles doivent être récupérés depuis les données métier, pas uniquement depuis l'attribut `id` du SVG.
