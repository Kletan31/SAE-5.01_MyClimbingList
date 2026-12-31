# API My Climbing List – V2

Version implémentée dans le backend (`backend/src/Controller/Api`). Toutes les routes sont préfixées par `/api`.

- JSON en **snake_case**, dates au format `AAAA-MM-JJ`, dates-heures en ISO 8601.
- Les ouvertures (blocs et voies) s'appellent **lignes** dans l'API, comme dans l'application.
- Testée par `php bin/phpunit` (dossier `backend/tests/Api`).

## Lancer l'API en local

```bash
cd backend
composer install
# .env.local : DATABASE_URL="mysql://UTILISATEUR:MOT_DE_PASSE@127.0.0.1:3306/myclimbinglist?serverVersion=8.4"
#              JWT_PASSPHRASE=une-phrase-secrete
php bin/console lexik:jwt:generate-keypair
composer db:reset          # base + données de démonstration
symfony serve              # ou : php -S 0.0.0.0:8000 -t public
```

Comptes de démonstration (mot de passe `mcl2026`) : `lea@example.com`, `xouxou@example.com`, `cam_grimpe@example.com`… (les comptes du `data.json`).
Les identifiants des salles et des lignes sont les mêmes que dans le `data.json` (Montaudran = 1, lignes 1 à 1300).
Après un `git pull` qui modifie la base : `composer db:reset`.

Depuis un émulateur Android, l'hôte est `http://10.0.2.2:8000` ; depuis un téléphone, l'IP du PC sur le réseau local (lancer le serveur sur `0.0.0.0`).

## Authentification

1. `POST /api/auth/login` avec `{"email": "...", "password": "..."}` renvoie `{"token": "...", "utilisateur": {...}}`.
2. Chaque appel authentifié envoie l'en-tête `Authorization: Bearer <token>`.
3. Le jeton expire au bout de 15 minutes, mais **chaque réponse authentifiée renvoie un nouveau jeton dans l'en-tête `X-Token`** : l'application le garde et l'utilise pour l'appel suivant. Tant que l'utilisateur est actif, il reste connecté.
4. Un `401` signifie : jeton absent, invalide ou expiré, ou compte désinscrit. Il faut alors se reconnecter.
5. La connexion est limitée à 5 échecs par quart d'heure : au-delà, le login répond `401` avec un message « trop de tentatives ».

## Erreurs

Toutes les erreurs ont le même format :

```json
{"code": 422, "erreur": "Données invalides.", "details": {"email": "Adresse email invalide.", "grimpes[0].top": "Le nombre de tops ne peut pas dépasser le nombre de montées."}}
```

| Code | Signification |
|------|---------------|
| 400 | Corps qui n'est pas du JSON valide |
| 401 | Non authentifié (jeton absent, invalide, expiré) |
| 403 | Action interdite (ex. : top sans inscription validée) |
| 404 | Ressource inexistante, **ou appartenant à un autre utilisateur** |
| 409 | Conflit (doublon, contest terminé ou complet…) : le message explique quoi faire |
| 422 | Données invalides, détail par champ dans `details` |

## Routes

| Méthode | Route | Accès | But | Réponses |
|---------|-------|-------|-----|----------|
| POST | `/auth/register` | Public | Créer un compte, renvoie `{token, utilisateur}` | `201` / `409` / `422` |
| POST | `/auth/login` | Public | Connexion, renvoie `{token, utilisateur}` | `200` / `401` |
| GET | `/me` | JWT | Lire son profil | `200` |
| PATCH | `/me` | JWT | Modifier son profil (champs fournis uniquement) | `200` / `409` / `422` |
| DELETE | `/me` | JWT | Se désinscrire (compte désactivé, partages retirés) | `204` |
| GET | `/me/progressions` | JWT | Part des lignes actives réussies, par salle et par type | `200` |
| GET | `/me/lignes` | JWT | Carnet : lignes grimpées et statistiques cumulées. Filtres `salle`, `type` | `200` |
| GET | `/me/suivis` | JWT | Salles avec lesquelles on partage ses séances | `200` |
| GET | `/salles` | Public | Lister les salles | `200` |
| GET | `/salles/{id}` | Public | Détail d'une salle | `200` / `404` |
| GET | `/salles/{id}/plan` | Public | Plan 2D (SVG) | `200` / `404` |
| PUT | `/salles/{id}/favorite` | JWT | Définir sa salle favorite (remplace l'ancienne) | `204` / `404` |
| DELETE | `/salles/{id}/favorite` | JWT | Retirer sa salle favorite | `204` / `404` |
| PUT | `/salles/{id}/suivi` | JWT | Partager ses séances avec la salle | `204` / `404` |
| DELETE | `/salles/{id}/suivi` | JWT | Arrêter le partage | `204` / `404` |
| GET | `/lignes` | Public | Topo. Filtres `salle`, `type` (`voie`/`bloc`), `statut` (`actif` par défaut, `demonte`, `tous`) | `200` / `422` |
| GET | `/lignes/{id}` | Public | Détail d'une ligne | `200` / `404` |
| GET | `/proprietes` | Public | Propriétés des lignes | `200` |
| GET | `/seances` | JWT | Ses séances, avec grimpes. Filtres `salle`, `from`, `to` ; `grimpes=0` pour les exclure | `200` / `422` |
| POST | `/seances` | JWT | Créer une séance et ses grimpes | `201` / `409` / `422` |
| GET | `/seances/{id}` | JWT | Détail d'une séance | `200` / `404` |
| PUT / PATCH | `/seances/{id}` | JWT | Modifier salle ou date ; `grimpes` fourni = remplace toutes les grimpes | `200` / `404` / `409` / `422` |
| DELETE | `/seances/{id}` | JWT | Supprimer une séance et ses grimpes | `204` / `404` |
| GET | `/grimpes` | JWT | Ses grimpes. Filtres `seance`, `ligne` | `200` |
| GET | `/grimpes/{id}` | JWT | Détail d'une grimpe | `200` / `404` |
| POST | `/seances/{id}/grimpes` | JWT | Ajouter une grimpe à une séance | `201` / `404` / `409` / `422` |
| PUT / PATCH | `/grimpes/{id}` | JWT | Modifier une grimpe (champs fournis uniquement) | `200` / `404` / `409` / `422` |
| DELETE | `/grimpes/{id}` | JWT | Supprimer une grimpe | `204` / `404` |
| GET | `/contests` | Public | Contests visibles. Filtres `salle`, `type`, `statut` | `200` / `422` |
| GET | `/contests/{id}` | Public | Détail d'un contest | `200` / `404` |
| GET | `/contests/{id}/lignes` | Public | Lignes qui comptent pour le contest. Filtre `salle` | `200` / `404` |
| GET | `/contests/{id}/participations` | JWT | Participants. Filtre `salle` | `200` / `404` |
| POST | `/contests/{id}/participations` | JWT | S'inscrire : `{"salle_id": 1}` | `201` / `409` / `422` |
| DELETE | `/contests/{id}/participations/{salleId}` | JWT | Se désinscrire | `204` / `404` |
| GET | `/contests/{id}/tops` | JWT | Tops du contest. Filtres `salle`, `user` | `200` / `404` |
| POST | `/contests/{id}/tops` | JWT | Valider une ligne : `{"ligne_id": 12}` | `201` / `403` / `409` / `422` |
| DELETE | `/contests/{id}/tops/{ligneId}` | JWT | Retirer un top | `204` / `404` |
| GET | `/classements` | JWT | Classement Alti Ligue le plus récent. `type` obligatoire, `date` et `salle` optionnels | `200` / `422` |

Les salles, les lignes et les contests se créent et se modifient dans le **back-office** (staff et direction), pas dans l'API.

## Formats

### Utilisateur (`/me`, `/auth/*`)

```json
{"id": 8, "email": "lea@example.com", "nom_utilisateur": "lea_d", "nom": "Dupont", "prenom": "Léa", "genre": "F", "langue": "fr", "date_inscription": "2026-08-15", "salle_favorite_id": 1}
```

- Inscription : `email`, `nom_utilisateur` (3 à 50 caractères : lettres, chiffres, `_ . -`) et `password` (8 caractères minimum) obligatoires ; `nom`, `prenom`, `genre` (`M`, `F`, `X`), `langue` (`fr`, `en`, `es`, `pt`) facultatifs.
- `PATCH /me` : mêmes champs. Pour changer de mot de passe : `{"mot_de_passe_actuel": "...", "nouveau_mot_de_passe": "..."}`.

### Salle

```json
{"id": 1, "nom": "Montaudran", "ville": "Toulouse", "pays": "FR", "image": "http://.../uploads/salles/altissimo-montaudran.jpg", "plan": "http://.../uploads/plans/altissimo-montaudran.svg", "masquer_cotations_recentes": false}
```

`image` et `plan` sont des URL complètes. Le plan est aussi servi par `GET /salles/{id}/plan`. Ses zones `R<n>` (voies) et `S<n>` (blocs) correspondent au champ `relais` des lignes.

### Ligne

```json
{"id": 12, "salle_id": 1, "type": "voie", "cotation": "6b+", "couleur": "Bleu", "couleur_hex": "#1e88e5", "style": "dévers",
 "propriete_id": 1, "propriete": {"id": 1, "nom": "resi", "couleur_hex": "#ff0000"},
 "secteur": "Mur principal", "relais": 7, "en_tete": true, "nom": null, "ouvreur": "Sarah",
 "date_creation": "2026-12-19", "statut": "actif", "date_demontage": null, "nouvelle": true}
```

- `en_tete` : la voie **peut** être faite en tête (toujours `false` pour un bloc).
- `nouvelle` : ouverte depuis moins de 7 jours (l'étoile de l'ancienne application).
- `cotation` vaut `null` si la salle masque les cotations des lignes récentes.
- `statut` : `actif` ou `demonte`. Une ligne n'est jamais supprimée. Les lignes démontées restent dans les séances et le carnet, et le topo les exclut par défaut.

### Progression (`/me/progressions`)

```json
[{"salle_id": 1, "voie": {"reussies": 12, "total": 75}, "bloc": {"reussies": 4, "total": 35}}]
```

### Carnet (`/me/lignes`)

```json
[{"ligne": {...}, "nb_seances": 2, "montees": 3, "tops": 2, "flash": true, "montees_tete": 0, "tops_tete": 0, "flash_tete": false,
  "reussie": true, "premiere_date": "2026-12-01", "derniere_date": "2026-12-20"}]
```

### Séance et grimpe

```json
{"id": 31, "salle_id": 1, "date": "2026-12-20", "nb_grimpes": 1, "cree_le": "2026-12-20T18:02:11+01:00", "modifie_le": "...",
 "grimpes": [{"id": 204, "seance_id": 31, "ligne_id": 12, "montee": 2, "top": 1, "flash": false, "montee_tete": 0, "top_tete": 0, "flash_tete": false}]}
```

Création en un appel :

```json
POST /api/seances
{"date": "2026-12-20", "grimpes": [{"ligne_id": 12, "montee": 2, "top": 1}, {"ligne_id": 40, "montee": 1, "top": 1, "flash": true}]}
```

Règles vérifiées par le serveur :

- `salle_id` peut être omis : la salle est alors celle de la première ligne ; `date` vaut aujourd'hui par défaut et ne peut pas être dans le futur.
- Une seule séance par salle et par jour : sinon `409`, avec l'id de la séance existante dans le message (il suffit d'y ajouter les grimpes).
- Chaque ligne doit appartenir à la salle de la séance et être montée à la date de la séance, et apparaître une seule fois.
- `top` ≤ `montee` et `top_tete` ≤ `montee_tete` ; `flash` implique au moins un top.
- Les champs `*_tete` sont refusés pour une ligne qui ne peut pas être faite en tête.

#### Consultation des séances (`GET /api/seances`)

Les filtres sont facultatifs et peuvent être combinés :

| Paramètre | Valeur | Effet |
|-----------|--------|-------|
| `salle` | ID de la salle | Limite les séances à cette salle |
| `from` | `AAAA-MM-JJ` | Date de début incluse |
| `to` | `AAAA-MM-JJ` | Date de fin incluse |
| `grimpes` | `0` | Retire le champ `grimpes` de la réponse, mais conserve `nb_grimpes` |

Exemple : `GET /api/seances?salle=1&from=2026-12-01&to=2026-12-31&grimpes=0`.

La réponse (`200`) contient uniquement les séances de l'utilisateur connecté, de la plus récente à la plus ancienne. Si aucune séance ne correspond, elle contient un tableau vide (`[]`). Une date invalide dans `from` ou `to` renvoie une erreur `422`.

### Contest

```json
{"id": 14, "nom": "Contest de Noël", "description_courte": "6 blocs, 5 essais max par bloc", "description": "...", "type": "bloc",
 "statut": "en_cours", "id_salles": [1], "date_debut": "2026-12-20", "date_fin": "2026-12-27", "cotation_min": null, "cotation_max": null,
 "id_lignes": [3, 8, 15], "payant": false, "par_equipe": false, "avec_zone": true, "avec_degaines": false, "masquer_cotations": false,
 "max_participants": null, "nb_participants": 4}
```

- `statut` (calculé) : `permanent` (sans date de fin), `a_venir`, `en_cours`, `termine`.
- `id_salles` vide : le contest est proposé dans toutes les salles.
- Lignes concernées : `id_lignes` si la liste est renseignée, sinon les lignes actives de la discipline entre `cotation_min` et `cotation_max`. `GET /contests/{id}/lignes` fait ce calcul.

### Participation et top

```json
{"id_contest": 14, "id_user": 8, "pseudo": "lea_d", "id_salle": 1, "statut": "valide", "date_inscription": "..."}
{"id_contest": 14, "id_user": 8, "pseudo": "lea_d", "id_salle": 1, "id_ligne": 3, "top": true, "zone": true, "degaines": null, "date": "..."}
```

- Inscription : `valide` d'office, ou `en_attente` si le contest est payant (validation par le staff dans le back-office). Refusée si le contest est terminé ou complet (`409`), ou s'il n'est pas proposé dans la salle (`422`).
- Top : il faut une inscription `valide` dans la salle de la ligne (`403` sinon), un contest en cours ou permanent (`409` sinon), et une ligne active qui compte pour le contest (`422` sinon). Pour une zone sans top (si le contest compte les zones) : `{"ligne_id": 3, "top": false, "zone": true}`.

### Classement

```json
[{"type": "voie", "date": "2026-12-23", "rang": 1, "id_user": 17, "pseudo": "Lorraine", "id_salle": 10, "score": 1681, "top": 80, "cotation_max": "7c+", "en_progression": false}]
```

- Calculé chaque jour par le serveur (`php bin/console app:classement:calculer`, à planifier en cron).
- `en_progression` : le rang s'est amélioré depuis le classement précédent.
- Formule provisoire : moyenne des 10 meilleures cotations réussies × 23. La vraie formule est à demander à Altissimo.

## Différences avec le `data.json` et les modèles Dart actuels

| Ressource | `data.json` / modèle Dart | API |
|-----------|---------------------------|-----|
| Salle | `localisation` | `ville` et `pays` (vraies villes) ; `image` et `plan` sont des URL complètes |
| Ligne | — | en plus : `couleur_hex`, `propriete` (objet), `nom`, `ouvreur`, `statut`, `date_demontage`, `nouvelle` |
| Utilisateur | `mail`, `mot_de_passe` | `email` ; le mot de passe n'est jamais renvoyé |
| Séance | `id_seance`, `id_user` (pas de salle) | `id`, `salle_id`, `grimpes` incluses ; l'utilisateur est toujours celui du jeton |
| Grimpe | `id_grimpe`, `id_seance`, `id_ligne` | `id`, `seance_id`, `ligne_id`, plus `montee_tete`, `top_tete`, `flash_tete` |
| Utilisateurs | CRUD `/users` | pas de liste des utilisateurs : uniquement son propre profil (`/me`) |
| Progressions | `GET /users/{id}/progressions` | `GET /me/progressions` |
| Lignes d'un utilisateur | `getLignes(userId: ...)` | `GET /me/lignes` (carnet) |
| Favori | `getFavori` / `setFavori` | `salle_favorite_id` de `/me`, `PUT` / `DELETE /salles/{id}/favorite` |
| Contests, participations, tops, classement | — | mêmes noms de champs que les modèles Dart, plus quelques champs (`statut`, `pseudo`, `nb_participants`…) |

## Pas encore disponible

- Réinitialisation du mot de passe par email (`/auth/password-reset`) : nécessite un serveur d'envoi de mails.
- Équipes de contest (`par_equipe`) : présentes en base, pas encore exposées.
- Historique des voies et import du fichier CSV des voies : en attente du script d'Altissimo.
