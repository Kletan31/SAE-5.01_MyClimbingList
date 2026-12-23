# Conception Base de données V6

Version implémentée dans le backend (entités Doctrine + migration `Version20261223101707`).

Les tables traitant de l'elo, des projets, des évènements et des messages popup ne sont pas encore présentes dans cette version.

Nouveau : décisions du CR du 17/12 appliquées (staff multi-salles, `en_tete` = « peut être faite en tête », ouvertures jamais supprimées, statut de désinscription des utilisateurs, nom de l'image stocké dans la salle). Les contests sont alignés sur ce qu'utilise l'application Flutter (salles multiples, liste d'ouvertures, participations, tops).

## Relations

- Salle 1:N Ouverture
- Propriete 1:N Ouverture
- Salle 1:N Seance
- Utilisateur 1:N Seance
- Seance 1:N Grimpe
- Ouverture 1:N Grimpe
- Utilisateur N:N Salle via Suivi
- Utilisateur 0:1 Salle favorite
- Utilisateur N:N Salle via utilisateur_salle_geree (salles gérées par le staff)
- Nouveau : Contest N:N Salle via contest_salle (aucune salle = toutes les salles)
- Nouveau : Contest N:N Ouverture via contest_ouverture
- Contest 1:N ContestEquipe
- Utilisateur N:N ContestEquipe via contest_equipe_membre
- Nouveau : Contest 1:N ContestInscription, Utilisateur 1:N ContestInscription, Salle 1:N ContestInscription
- Nouveau : Contest 1:N ContestResultat, Utilisateur 1:N ContestResultat, Ouverture 1:N ContestResultat
- Utilisateur 1:N Classement
- Salle 1:N Classement

## Tables

Les colonnes `cree_le` / `modifie_le` sont gérées automatiquement (trait `Horodatage`).

### Salle

Une salle d'escalade Altissimo

| Attribut                     | Type                  | Nullable | Description                    |
|------------------------------|-----------------------|----------|--------------------------------|
| id                           | INT PK AUTO_INCREMENT | Non      | Identifiant                    |
| nom                          | VARCHAR(100)          | Non      | Nom                            |
| ville                        | VARCHAR(100)          | Oui      | Ville                          |
| pays                         | VARCHAR(2)            | Oui      | Code pays ISO                  |
| masquer_cotations_recentes   | BOOLEAN               | Non      | Masquer cotations récentes     |
| image                        | VARCHAR(255)          | Oui      | Nouveau : nom du fichier image, stocké dans `public/uploads/salles` (URL de base gérée par l'API) |
| plan                         | VARCHAR(255)          | Oui      | Nouveau : nom du fichier SVG du plan 2D |

Nouveau : pas de table Favori. Une seule salle favorite par utilisateur (`utilisateur.salle_favorite_id`), comme dans l'application.

### Utilisateur

Un utilisateur de MCL

| Attribut             | Type                  | Nullable | Description                           |
|----------------------|-----------------------|----------|---------------------------------------|
| id                   | INT PK AUTO_INCREMENT | Non      | Identifiant                           |
| nom                  | VARCHAR(100)          | Oui      | Nom                                   |
| prenom               | VARCHAR(100)          | Oui      | Prénom                                |
| nom_utilisateur      | VARCHAR(50) UNIQUE    | Non      | Pseudonyme                            |
| email                | VARCHAR(180) UNIQUE   | Non      | Identifiant connexion                 |
| password             | VARCHAR(255)          | Non      | Hash du mot de passe                  |
| genre                | VARCHAR(1)            | Oui      | Genre                                 |
| langue               | VARCHAR(5)            | Non      | Langue, ex. fr                        |
| date_inscription     | DATETIME              | Non      | Inscription                           |
| salle_favorite_id    | INT FK Salle(id)      | Oui      | Salle favorite                        |
| roles                | JSON                  | Non      | Rôles : ROLE_USER, ROLE_STAFF, ROLE_DIRECTION |
| statut               | VARCHAR(10)           | Non      | Nouveau : `actif`, `desinscrit` ou `anonymise` (défaut `actif`) |
| date_desinscription  | DATETIME              | Oui      | Nouveau : date de passage en désinscrit |

Nouveau : un utilisateur n'est jamais supprimé directement. Il passe en `desinscrit`, puis en `anonymise`. Un compte non actif ne peut plus se connecter (ni au back-office, ni à l'API, y compris avec un jeton déjà émis).

### utilisateur_salle_geree

Salles dont un membre du staff a la charge (un staff peut gérer plusieurs salles, CR du 17/12).

| Attribut        | Type                     | Nullable | Description |
|-----------------|--------------------------|----------|-------------|
| utilisateur_id  | INT FK Utilisateur(id)   | Non      | Staff       |
| salle_id        | INT FK Salle(id)         | Non      | Salle gérée |

Clé primaire (utilisateur_id, salle_id).

### Ouverture

Bloc ou voie d'escalade

| Attribut        | Type               | Nullable | Description                               |
|-----------------|--------------------|----------|-------------------------------------------|
| id              | INT PK AUTO_INCREMENT | Non   | Identifiant                               |
| salle_id        | INT FK Salle(id)   | Non      | Salle propriétaire                        |
| propriete_id    | INT FK Propriete(id) | Non    | Propriété, anciennement profil            |
| type            | VARCHAR(5)         | Non      | `bloc` ou `voie`                          |
| cotation        | VARCHAR(50)        | Non      | Cotation                                  |
| couleur         | VARCHAR(50)        | Oui      | Couleur textuelle                         |
| couleur_hex     | VARCHAR(11)        | Oui      | Code hex                                  |
| date_creation   | DATE               | Non      | Création / ouverture                      |
| relais          | INT                | Oui      | Numéro du relais (corde)                  |
| secteur         | VARCHAR(100)       | Oui      | Secteur                                   |
| statut          | VARCHAR(10)        | Non      | `actif` ou `demonte`                      |
| date_demontage  | DATE               | Oui      | Démontage                                 |
| en_tete         | BOOLEAN            | Non      | La voie **peut** être faite en tête (toujours faux pour un bloc) |
| nom             | VARCHAR(50)        | Oui      | Nom de l'ouverture                        |
| ouvreur         | VARCHAR(50)        | Oui      | Équipe ou personne qui a ouvert la ligne  |
| style           | VARCHAR(50)        | Oui      | Style : dalle, vertical, dévers, toit...  |

Nouveau : une ouverture n'est jamais supprimée, elle passe au statut `demonte` (la date de démontage est alors renseignée automatiquement).
Nouveau : une ouverture est considérée comme « nouvelle » pendant 7 jours après sa création (calculé, non stocké).

### Propriete

Propriétés disponibles pour les ouvertures avec leur code couleur.

| Attribut        | Type               | Nullable | Description                               |
|-----------------|--------------------|----------|-------------------------------------------|
| id              | INT PK AUTO_INCREMENT | Non   | Identifiant                               |
| nom             | VARCHAR(50) UNIQUE | Non      | Nom de la propriété                       |
| couleur_hex     | VARCHAR(7)         | Non      | Couleur hexadécimale associée             |

### Séance

Séance d'escalade d'un utilisateur

| Attribut          | Type                     | Nullable | Description               |
|-------------------|--------------------------|----------|---------------------------|
| id                | INT PK AUTO_INCREMENT    | Non      | Identifiant               |
| utilisateur_id    | INT FK Utilisateur(id)   | Non      | Grimpeur                  |
| salle_id          | INT FK Salle(id)         | Non      | Salle de séance           |
| date_seance       | DATE                     | Non      | Date                      |
| cree_le           | DATETIME                 | Non      | Création                  |
| modifie_le        | DATETIME                 | Non      | Modification              |

Unicité sur (utilisateur_id, salle_id, date_seance).

### Grimpe

Détail d'une des lignes grimpées dans une séance (ligne de pratique du CDC)

| Attribut    | Type                | Nullable | Description                 |
|-------------|---------------------|----------|-----------------------------|
| id          | INT PK AUTO_INCREMENT | Non    | Identifiant                 |
| seance_id   | INT FK Seance(id)   | Non      | Séance                      |
| ouverture_id | INT FK Ouverture(id) | Non    | Ouverture grimpée           |
| montee      | INT                 | Non      | Nombre de montées/essais    |
| top         | INT                 | Non      | Nombre de tops              |
| flash       | BOOLEAN             | Non      | Réussite au premier essai   |
| montee_tete | INT                 | Non      | Nombre de montées/essais (en tête) |
| top_tete    | INT                 | Non      | Nombre de tops (en tête)    |
| flash_tete  | BOOLEAN             | Non      | Réussite au premier essai (en tête) |
| cree_le     | DATETIME            | Non      | Création                    |
| modifie_le  | DATETIME            | Non      | Modification                |

Unicité sur (seance_id, ouverture_id). Stats de montées à 0/false par défaut.

### Suivi

Autorisations accordées à une salle pour consulter les séances d'un utilisateur

| Attribut        | Type                     | Nullable | Description            |
|-----------------|--------------------------|----------|------------------------|
| id              | INT PK AUTO_INCREMENT    | Non      | Identifiant            |
| utilisateur_id  | INT FK Utilisateur(id)   | Non      | Utilisateur suivi      |
| salle_id        | INT FK Salle(id)         | Non      | Salle autorisée        |
| cree_le         | DATETIME                 | Non      | Création autorisation  |

Unicité sur (utilisateur_id, salle_id).

### Contest

Un contest proposé dans une ou plusieurs salles, ou dans toutes les salles. Il est permanent (sans date de fin) ou évènementiel (avec dates).

| Attribut           | Type                       | Nullable | Description                                                         |
|--------------------|----------------------------|----------|---------------------------------------------------------------------|
| id                 | INT PK AUTO_INCREMENT      | Non      | Identifiant (API : `id`)                                            |
| nom                | VARCHAR(255)               | Non      | Nom (API : `nom`)                                                   |
| description_courte | VARCHAR(255)               | Oui      | Description courte                                                  |
| description        | TEXT                       | Oui      | Description (API : `description`)                                   |
| discipline         | VARCHAR(5)                 | Non      | `voie` ou `bloc`, mêmes valeurs que Ouverture.type (API : `type`)   |
| format             | VARCHAR(30)                | Oui      | Format du contest                                                   |
| date_debut         | DATE                       | Oui      | null = contest permanent (API : `date_debut`)                       |
| date_fin           | DATE                       | Oui      | null = contest permanent (API : `date_fin`)                         |
| cotation_min       | VARCHAR(50)                | Oui      | Cotation minimale des ouvertures concernées (API : `cotation_min`)  |
| cotation_max       | VARCHAR(50)                | Oui      | Cotation maximale des ouvertures concernées (API : `cotation_max`)  |
| cree_par_id        | INT FK Utilisateur(id)     | Oui      | Créateur                                                            |
| contest_initial_id | INT FK Contest(id)         | Oui      | Contest d'origine (contests permanents régénérés)                   |
| visible            | BOOLEAN                    | Non      | Visible par les grimpeurs                                           |
| payant             | BOOLEAN                    | Non      | Inscription payante, validée par le staff (API : `payant`)          |
| par_equipe         | BOOLEAN                    | Non      | Contest par équipe                                                  |
| permanent_actif    | BOOLEAN                    | Non      | Contest permanent actif                                             |
| avec_zone          | BOOLEAN                    | Non      | Comptage des zones                                                  |
| avec_degaines      | BOOLEAN                    | Non      | Comptage des dégaines                                               |
| masquer_cotations  | BOOLEAN                    | Non      | Masquer les cotations                                               |
| trier_par_nom      | BOOLEAN                    | Non      | Trier les ouvertures par nom                                        |
| combine            | BOOLEAN                    | Non      | Contest combiné                                                     |
| max_participants   | INT                        | Oui      | Nombre maximum de participants                                      |
| cree_le / modifie_le | DATETIME                 | Non      | Horodatage                                                          |

Nouveau : `salle_id` est remplacé par la table `contest_salle` (API : `id_salles`), car un contest évènementiel peut concerner plusieurs salles.
Le statut n'est pas stocké : il se déduit des dates (`date_fin` null = permanent, `date_debut` future = à venir, `date_fin` passée = terminé, sinon en cours).
Nouveau : les ouvertures du contest sont celles de `contest_ouverture` si la liste est renseignée (API : `id_lignes`, contests évènementiels), sinon celles de la discipline dont la cotation est comprise entre `cotation_min` et `cotation_max` (contests permanents). Dans les deux cas, seulement dans les salles du contest.

### contest_salle

Nouveau : salles où un contest est proposé. Aucune ligne = toutes les salles.

| Attribut   | Type               | Nullable | Description |
|------------|--------------------|----------|-------------|
| contest_id | INT FK Contest(id) | Non      | Contest     |
| salle_id   | INT FK Salle(id)   | Non      | Salle       |

Clé primaire (contest_id, salle_id).

### contest_ouverture

Nouveau : ouvertures choisies explicitement pour un contest évènementiel.

| Attribut     | Type                   | Nullable | Description |
|--------------|------------------------|----------|-------------|
| contest_id   | INT FK Contest(id)     | Non      | Contest     |
| ouverture_id | INT FK Ouverture(id)   | Non      | Ouverture   |

Clé primaire (contest_id, ouverture_id).

### ContestEquipe

Équipe d'un contest par équipe.

| Attribut   | Type                  | Nullable | Description  |
|------------|-----------------------|----------|--------------|
| id         | INT PK AUTO_INCREMENT | Non      | Identifiant  |
| contest_id | INT FK Contest(id)    | Non      | Contest      |
| nom        | VARCHAR(255)          | Non      | Nom          |
| cree_le    | DATETIME              | Non      | Création     |
| modifie_le | DATETIME              | Non      | Modification |

### contest_equipe_membre

Membres d'une équipe de contest.

| Attribut       | Type                       | Nullable | Description |
|----------------|----------------------------|----------|-------------|
| equipe_id      | INT FK ContestEquipe(id)   | Non      | Équipe      |
| utilisateur_id | INT FK Utilisateur(id)     | Non      | Membre      |

Clé primaire (equipe_id, utilisateur_id).

### ContestInscription

Nouveau : participation d'un grimpeur à un contest, dans une salle (API : `/contests/{id}/participations`).

| Attribut       | Type                    | Nullable | Description                                       |
|----------------|-------------------------|----------|---------------------------------------------------|
| id             | INT PK AUTO_INCREMENT   | Non      | Identifiant                                       |
| contest_id     | INT FK Contest(id)      | Non      | Contest (API : `id_contest`)                      |
| utilisateur_id | INT FK Utilisateur(id)  | Non      | Grimpeur (API : `id_user`)                        |
| salle_id       | INT FK Salle(id)        | Non      | Salle de participation (API : `id_salle`)         |
| statut         | VARCHAR(10)             | Non      | `valide`, `en_attente` (contest payant) ou `refuse` (API : `statut`) |
| cree_le / modifie_le | DATETIME          | Non      | Date d'inscription / modification                 |

Unicité sur (contest_id, utilisateur_id, salle_id).

### ContestResultat

Nouveau : résultat d'un grimpeur sur une ouverture d'un contest (API : `/contests/{id}/tops`).

| Attribut       | Type                    | Nullable | Description                                       |
|----------------|-------------------------|----------|---------------------------------------------------|
| id             | INT PK AUTO_INCREMENT   | Non      | Identifiant                                       |
| contest_id     | INT FK Contest(id)      | Non      | Contest (API : `id_contest`)                      |
| utilisateur_id | INT FK Utilisateur(id)  | Non      | Grimpeur (API : `id_user`)                        |
| ouverture_id   | INT FK Ouverture(id)    | Non      | Ouverture (API : `id_ligne`)                      |
| top            | BOOLEAN                 | Non      | Ouverture toppée                                  |
| zone           | BOOLEAN                 | Non      | Zone atteinte (si le contest compte les zones)    |
| degaines       | INT                     | Oui      | Dégaines atteintes (si le contest compte les dégaines) |
| cree_le / modifie_le | DATETIME          | Non      | Horodatage                                        |

Unicité sur (contest_id, utilisateur_id, ouverture_id).
La salle n'est pas stockée : c'est celle de l'ouverture (API : `id_salle`).

### Classement

Classement Alti Ligue, calculé par le serveur (une photo par jour et par discipline).

Entrée API : `GET /classements?type=voie|bloc`

| Attribut       | Type                    | Nullable | Description                                                    |
|----------------|-------------------------|----------|----------------------------------------------------------------|
| id             | INT PK AUTO_INCREMENT   | Non      | Identifiant                                                    |
| type           | VARCHAR(5)              | Non      | `voie` ou `bloc` (API : `type`)                                |
| date           | DATE                    | Non      | Date du calcul du classement (API : `date`)                    |
| rang           | INT                     | Non      | Rang (API : `rang`)                                            |
| utilisateur_id | INT FK Utilisateur(id)  | Non      | Grimpeur, son nom_utilisateur est renvoyé (API : `pseudo`)     |
| salle_id       | INT FK Salle(id)        | Oui      | Salle de rattachement du grimpeur (API : `id_salle`)           |
| score          | INT                     | Non      | Score (API : `score`)                                          |
| top            | INT                     | Non      | Nombre de tops (API : `top`)                                   |
| cotation_max   | VARCHAR(50)             | Oui      | Cotation maximale réussie (API : `cotation_max`)               |
| en_progression | BOOLEAN                 | Non      | Progression depuis le dernier classement (API : `en_progression`) |

Unicité sur (type, date, utilisateur_id). Index sur (type, date, rang).
`salle_id` est renseigné à partir de la salle favorite de l'utilisateur au moment du calcul.
Nouveau : le classement est stocké chaque jour (historique), ce qui permet de calculer `en_progression`.

## Droits d'accès

- Direction : accès global.
- Staff : accès limité aux salles qu'il gère et aux séances des utilisateurs qui suivent ces salles (CR du 17/12 : l'accès aux informations des utilisateurs n'est pas gênant).
- Utilisateur : accès à ses propres séances et grimpes uniquement (protection contre les failles IDOR).

## Points à clarifier

- Formule de calcul du score Alti Ligue.
- `format`, `description_courte`, `combine`, `permanent_actif`… ne sont pas encore utilisés par l'application : à garder ?
- Délai entre la désinscription et l'anonymisation d'un compte.
- Import des voies depuis le fichier CSV (routine PHP ou chargement SQL + `MERGE`) : en attente du script.

## Hypothèses pour les évènements et messages

message_popup(id (INT), code (VARCHAR(50)), cree_le (DATETIME))

message_popup_traduction(id (INT), #popup_id (INT), langue (VARCHAR(5)), titre (VARCHAR(200)), contenu (TEXT))

message_popup_vue(id (INT), #utilisateur_id (INT), #popup_id (INT), vu_le (DATETIME))

evenement_bloc(id (INT), nom (VARCHAR(255)), slug (VARCHAR(255)), #salle_id (INT), date (DATE), cree_le (DATETIME))

evenement_bloc_phase(id (INT), #evenement_id (INT), nom (VARCHAR(100)), heure_debut (TIME), heure_fin (TIME), capacite (INT))

evenement_bloc_ouverture(id (INT), #evenement_id (INT), #ouverture_id (INT), points (INT), avec_zone (BOOLEAN), ordre_affichage (INT))

evenement_bloc_participant(id (INT), #evenement_id (INT), prenom (VARCHAR(100)), nom (VARCHAR(100)), email (VARCHAR(254)), genre (CHAR(1)), cree_le (DATETIME))

evenement_bloc_equipe(id (INT), #evenement_id (INT), #participant_1_id (INT), #participant_2_id (INT), #phase_id (INT), type_equipe (VARCHAR(20)), paiement_valide (BOOLEAN), jeton_acces (VARCHAR(64)), cree_le (DATETIME))

evenement_bloc_performance(id (INT), #participant_id (INT), #bloc_id (INT), top (BOOLEAN), zone (BOOLEAN), cree_le (DATETIME), modifie_le (DATETIME))

evenement_voie(id (INT), nom (VARCHAR(255)), slug (VARCHAR(255)), #salle_id (INT), date (DATE), cree_le (DATETIME))

evenement_voie_phase(id (INT), #evenement_id (INT), nom (VARCHAR(100)), heure_debut (TIME), heure_fin (TIME), capacite (INT))

evenement_voie_ouverture(id (INT), #evenement_id (INT), #ouverture_id (INT), ordre_affichage (INT))

evenement_voie_participant(id (INT), #evenement_id (INT), #phase_id (INT), prenom (VARCHAR(100)), nom (VARCHAR(100)), email (VARCHAR(254)), genre (CHAR(1)), paiement_valide (BOOLEAN), jeton_acces (VARCHAR(64)), cree_le (DATETIME))

evenement_voie_performance(id (INT), #participant_id (INT), #voie_id (INT), numero_prise (INT), prise_plus (BOOLEAN), cree_le (DATETIME), modifie_le (DATETIME))
