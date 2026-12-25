# Prompt de portage de la carte 2D vers Flutter

Copie-colle le prompt ci-dessous dans l'IA chargée d'implémenter la fonctionnalité.

---

## Mission

Tu es un développeur Flutter senior chargé de porter la fonctionnalité de carte 2D interactive du projet My Climbing List vers une nouvelle application Flutter. Le backend cible est une API REST Symfony. La carte représente le plan intérieur d'une salle d'escalade : ce n'est pas une carte géographique et il ne faut utiliser ni GPS, ni tuiles, ni Leaflet.

L'objectif est de produire une fonctionnalité fiable, maintenable, accessible et testée, qui conserve le comportement fonctionnel actuel tout en préparant le remplacement des données temporaires hardcodées par l'API Symfony.

## Contexte fonctionnel existant

La version web actuelle :

- sélectionne une salle par `salle_id` ;
- charge le plan SVG correspondant à `/static/core/media/map/<salle_id>.svg` ;
- possède deux disciplines : voies et blocs ;
- affiche un plan et une liste d'ouvertures ;
- permet de basculer entre plan et liste ;
- permet de sélectionner un relais de voie ou un secteur de bloc ;
- filtre la liste pour ne conserver que les ouvertures de la zone sélectionnée ;
- permet de zoomer et déplacer le plan ;
- mémorise la discipline, la zone active et certaines positions de défilement ;
- masque les zones du SVG qui ne possèdent aucune ouverture dans la discipline courante.

Les fichiers et données de référence sont fournis dans le dossier `docs/map_data/` du projet source. Les SVG doivent être considérés comme la référence graphique temporaire du POC.

## Contraintes graphiques et convention des identifiants

Chaque plan possède généralement un `viewBox="0 0 2000 2000"` et un identifiant racine correspondant au nom technique de la salle. Les plans sont des SVG avec des groupes :

- `#voie` : zones liées aux voies ;
- `#bloc` : zones liées aux blocs ;
- `R<number>` : relais ou zone de voie, par exemple `R7` ;
- `S<number>` : secteur ou zone de bloc, par exemple `S7`.

Les groupes interactifs contiennent un cercle visuel. Le contrat de jointure historique est :

```text
voie + relais 7  => mapElementId "R7"
bloc + secteur 7 => mapElementId "S7"
```

Ne casse pas cette convention. Elle doit être encapsulée dans un modèle Flutter explicite, et non dispersée dans les widgets.

## Résultat attendu

Implémente une page de topo composée au minimum de :

```text
GuidebookPage
├── DisciplineTabs            // Voies / Blocs
├── DisplayModeToggle         // Plan / Liste
└── GuidebookContent
    ├── ClimbingMapView
    │   ├── InteractiveViewer
    │   │   └── Stack
    │   │       ├── SVG du plan
    │   │       └── overlays interactifs des zones
    │   └── état de chargement / erreur / absence de données
    └── RouteListView
```

Utilise une architecture claire, par exemple :

- `data/` pour les DTO et le client REST ;
- `domain/` pour les modèles métier et les règles de correspondance ;
- `presentation/` pour les écrans, widgets et l'état ;
- `map/` pour le chargement du SVG, les overlays et le zoom.

Tu peux choisir Riverpod, Bloc ou une autre solution cohérente déjà utilisée par le projet cible. Ne mélange pas l'état métier, l'état de sélection et le rendu graphique dans un seul widget.

## Choix technique recommandé

Utilise :

1. le SVG comme fond graphique ;
2. des zones interactives Flutter superposées au SVG ;
3. `InteractiveViewer` pour le zoom et le déplacement ;
4. `Stack` avec un repère de coordonnées identique au `viewBox` SVG ;
5. `GestureDetector` ou `InkWell` pour les zones ;
6. `flutter_svg` ou une solution SVG équivalente pour le rendu.

Évite de dépendre d'un clic DOM sur un groupe SVG. Flutter doit contrôler les interactions avec des overlays afin de garantir :

- la sélection fiable ;
- l'état actif ;
- les tests ;
- l'accessibilité ;
- l'animation et le style ;
- la compatibilité avec plusieurs plateformes.

Si une solution de parsing SVG permet de récupérer les groupes et leurs coordonnées de manière robuste, elle peut être utilisée pour générer les overlays. Sinon, utilise un fichier de métadonnées de zones associé à chaque SVG. Ne déduis pas silencieusement des coordonnées approximatives.

## Modèles de données Flutter

Crée au minimum des modèles immuables et typés similaires à :

```dart
enum ClimbingDiscipline { route, bloc }
enum GuidebookDisplayMode { map, list }
enum MapZoneType { relay, sector }

class GymMap {
  final int gymId;
  final String technicalName;
  final String assetPathOrUrl;
  final double width;
  final double height;
  final String viewBox;
  final List<MapZone> zones;
}

class MapZone {
  final String id;              // R7 ou S7
  final MapZoneType type;
  final ClimbingDiscipline discipline;
  final String label;
  final double x;
  final double y;
  final double hitRadius;
}

class ClimbingRoute {
  final int id;
  final ClimbingDiscipline discipline;
  final String zoneId;          // R... ou S...
  final String? grade;
  final String? color;
  final String? style;
  final String? profile;
  final RouteUserStatus status;
}
```

Ajoute la validation suivante :

- une zone voie doit commencer par `R` ;
- une zone bloc doit commencer par `S` ;
- `zoneId` doit être non vide ;
- les coordonnées doivent appartenir au `viewBox` ;
- deux zones interactives d'une même discipline ne doivent pas avoir le même identifiant ;
- une ouverture référencée par une zone inconnue doit produire une erreur explicite ou un état de données invalides, jamais un résultat silencieux.

## API REST Symfony cible

Prépare le client pour un endpoint agrégé :

```http
GET /api/gyms/{gymId}/guidebook
```

Réponse cible :

```json
{
  "id": 3,
  "name": "Montaudran",
  "map": {
    "assetUrl": "/uploads/maps/3.svg",
    "technicalName": "montaudran",
    "viewBox": "0 0 2000 2000",
    "width": 2000,
    "height": 2000
  },
  "zones": [
    {
      "id": "R7",
      "type": "relay",
      "discipline": "route",
      "label": "7",
      "x": 1082.16,
      "y": 487.61,
      "hitRadius": 35
    }
  ],
  "routes": [
    {
      "id": 42,
      "discipline": "route",
      "zoneId": "R7",
      "grade": "6a",
      "color": "#E54617",
      "status": "project"
    }
  ]
}
```

Prévois aussi la possibilité d'endpoints séparés :

```text
GET /api/gyms/{gymId}/map
GET /api/gyms/{gymId}/zones
GET /api/gyms/{gymId}/routes?discipline=route
```

Le code doit pouvoir remplacer facilement le repository local POC par le repository REST. Les widgets ne doivent pas connaître les détails HTTP.

## POC temporaire hardcodé

Commence par un `GuidebookLocalRepository` qui lit les données de `docs/map_data/` ou des assets Flutter copiés depuis ce dossier. Le POC doit :

- exposer au moins les 13 salles présentes ;
- charger le SVG correspondant à l'identifiant ;
- fournir les zones décrites dans le manifeste ;
- fournir quelques ouvertures de démonstration par zone ;
- permettre de vérifier les états voie/bloc et plan/liste sans backend.

Ne duplique pas arbitrairement les SVG dans plusieurs endroits. Définis une seule source d'assets Flutter et documente le chemin de copie. Ajoute ensuite `GuidebookApiRepository` avec le même contrat d'interface.

## Rendu, coordonnées et zoom

Le `viewBox` SVG est le repère logique. Le widget de fond et les overlays doivent être placés dans un canvas logique de la même taille que le `viewBox`, puis transformés ensemble par `InteractiveViewer`.

Exigences :

- ne pas positionner les overlays en coordonnées écran ;
- respecter le ratio largeur/hauteur ;
- supporter l'orientation portrait et paysage ;
- éviter les débordements ;
- fournir des contrôles de zoom si l'accessibilité mobile le nécessite ;
- conserver un zoom minimum de 0.5 et maximum de 10, sauf justification ;
- autoriser le déplacement à zoom 1 ;
- ne pas reconstruire inutilement le SVG à chaque clic ;
- utiliser des `ValueKey` stables basées sur `gymId`, discipline et zoneId.

Pour le hitbox :

- rendre la zone cliquable plus grande que le cercle visuel si nécessaire ;
- ne pas modifier la géométrie du fond ;
- afficher un état actif clairement visible ;
- permettre l'activation par clavier/sémantique sur desktop et lecteur d'écran lorsque possible.

## Comportement de sélection

Au clic sur une zone :

1. désélectionner l'ancienne zone ;
2. activer la nouvelle zone ;
3. agrandir ou mettre en évidence le marqueur ;
4. filtrer les ouvertures sur `route.zoneId == selectedZoneId` ;
5. faire défiler la liste vers le début ou vers la zone sélectionnée ;
6. conserver la sélection dans l'état de page ;
7. annoncer la sélection via une sémantique accessible.

Lors d'un changement de discipline :

1. remplacer la liste des zones visibles ;
2. masquer les zones de l'autre discipline ;
3. conserver une sélection par discipline si elle existe ;
4. sélectionner la première zone disponible seulement si aucune sélection valide n'existe ;
5. mettre à jour la liste des ouvertures ;
6. ne jamais afficher une zone vide comme zone active.

Lors d'un changement plan/liste :

- ne pas perdre la discipline ;
- ne pas perdre la zone active ;
- ne pas recharger inutilement le SVG ;
- restaurer la position de liste si elle est mémorisée ;
- afficher un état vide explicite si aucune ouverture n'est disponible.

## États à gérer explicitement

Implémente et teste les états suivants :

- chargement du plan ;
- chargement des ouvertures ;
- succès ;
- SVG introuvable ;
- API indisponible ;
- réponse invalide ;
- salle inconnue ;
- salle sans voies ;
- salle sans blocs ;
- discipline sans zone ;
- zone sans ouverture ;
- ouverture avec zone inconnue ;
- absence de sélection ;
- mode hors ligne si le projet le prévoit.

Ne remplace pas une erreur par une liste vide sans distinguer les deux situations. Affiche un message utilisateur et conserve une erreur exploitable dans les logs.

## Style visuel à reprendre

Les classes actuelles sont décrites dans `docs/map_data/svg-style-reference.css` :

- `primaryColor` : orange normal ;
- `primaryColor active` : bleu actif ;
- `bgGray`, `bgWhite`, `bgVert` ;
- `largeStroke`, `regularStroke` ;
- `blackStroke`, `grayStroke` ;
- `roundStroke`, `fillNone`.

Reproduis le sens visuel, pas nécessairement les classes CSS. Centralise les couleurs dans un thème Flutter. Le statut d'une ouverture (projet, réussie, récente) doit rester distinct de la couleur graphique du plan.

## Tests obligatoires

Écris des tests unitaires pour :

- conversion `salle_id -> asset SVG` ;
- parsing du manifeste ;
- validation des préfixes `R` et `S` ;
- filtrage des routes par discipline ;
- filtrage des routes par zone ;
- mémorisation/restauration de la sélection ;
- suppression logique des zones vides ;
- réponse API invalide ;
- zone inexistante ;
- salle sans voie ou sans bloc.

Écris des tests widget pour :

- affichage du SVG ;
- présence des marqueurs de la discipline ;
- clic sur une zone et filtrage de la liste ;
- changement Voies/Blocs ;
- changement Plan/Liste ;
- état d'erreur ;
- interaction avec `InteractiveViewer`.

Ajoute au moins un test d'orchestration qui vérifie :

```text
chargement salle
→ affichage du plan
→ clic R7
→ liste limitée aux ouvertures de R7
→ passage liste
→ retour plan
→ R7 toujours actif
```

## Qualité de code attendue

- Dart null-safe ;
- modèles immuables ;
- pas de `dynamic` non justifié ;
- pas de `catch` silencieux ;
- pas de logique réseau dans les widgets ;
- pas de coordonnées magiques dispersées ;
- constantes centralisées ;
- logs utiles et non sensibles ;
- tests reproductibles ;
- documentation du choix de bibliothèque ;
- code compatible avec le formatage et l'analyse statique du projet.

Avant de conclure :

1. formate le code ;
2. exécute l'analyse statique ;
3. exécute les tests unitaires et widget ;
4. vérifie visuellement au moins trois salles, dont Albi (`4.svg`) ;
5. vérifie les deux disciplines ;
6. vérifie portrait, paysage, zoom, déplacement et retour plan/liste ;
7. indique précisément les fichiers créés/modifiés et les limites restantes.

Ne prétends pas avoir branché Symfony si le backend n'est pas disponible. Dans ce cas, livre une interface de repository prête à brancher et un POC local fonctionnel.

---

## Critères d'acceptation

La fonctionnalité est considérée comme portée lorsque :

- les SVG actuels sont affichés sans déformation ;
- les 13 salles sont sélectionnables ;
- les zones `R...` et `S...` sont correctement associées à leur discipline ;
- un clic sur une zone filtre la liste ;
- le zoom et le déplacement fonctionnent sur mobile ;
- le mode liste et le mode plan partagent le même état ;
- les erreurs et données incohérentes sont visibles ;
- le POC local peut être remplacé par le repository REST sans modifier les widgets ;
- les tests couvrent les règles de jointure et les interactions principales.
