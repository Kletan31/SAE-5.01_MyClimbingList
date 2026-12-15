# Conception Base de données V5

Les tables traitant de l'elo, des projets, des contests et des évènements ne sont pas encore présentes dans cette version.

Nouveau : les tables des contests sont ajoutées à partir des entrées de l'API contest (`/contests` et `/classements`) utilisées par l'application Flutter.

## Relations

- Salle 1:N Ouverture
- Salle 1:N Seance
- Utilisateur 1:N Seance
- Seance 1:N Grimpe
- Ouverture 1:N Grimpe
- Utilisateur N:N Salle via Suivi
- Utilisateur 0:1 Salle favorite
- Nouveau : Salle 1:N Contest 
- Nouveau : Contest 1:N ContestEquipe
- Nouveau : Utilisateur N:N ContestEquipe via ContestEquipeMembre
- Nouveau : Utilisateur 1:N Classement
- Nouveau : Salle 1:N Classement

## Tables

### Salle

Une salle d'escalade Altissimo

| Attribut                     | Type                  | Nullable | Description                    |
|------------------------------|-----------------------|----------|--------------------------------|
| id                           | INT PK AUTO_INCREMENT | Non      | Identifiant                    |
| nom                          | VARCHAR(100)          | Non      | Nom                            |
| ville                        | VARCHAR(100)          | Oui      | Ville                          |
| pays                         | VARCHAR(2)            | Oui      | Code pays ISO                  |
| masquer_cotations_recentes   | BOOLEAN               | Non      | Masquer cotations récentes     |
| image                        | VARCHAR(255)          | Oui      | Nom de l'image ou URL          |

A clarifier : stockage des images. 

NEW : ajouter une table Favori(salle_id, utilisateur_id)
Va servir à la fonctionnalité : salle mise en favori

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
| roles                | JSON                  | Non      | Rôle                                  |

A voir pour les salles que la staff peut gérer.

### Ouverture

Bloc ou voie d'escalade

| Attribut        | Type               | Nullable | Description                               |
|-----------------|--------------------|----------|-------------------------------------------|
| id              | INT PK AUTO_INCREMENT | Non   | Identifiant                               |
| salle_id        | INT FK Salle(id)   | Non      | Salle propriétaire                        |
| type            | VARCHAR(5)         | Non      | bloc, voie…                               |
| cotation        | VARCHAR(50)        | Non      | Cotation                                  |
| couleur         | VARCHAR(50)        | Oui      | Couleur textuelle                         |
| couleur_hex     | VARCHAR(11)        | Oui      | Code hex                                  |
| date_creation   | DATE               | Non      | Création / ouverture                      |
| relais          | INT                | Oui      | Numéro d'identification du relais         |
| secteur         | VARCHAR(100)       | Oui      | Secteur                                   |
| statut          | VARCHAR(10)        | Non      | État                                      |
| date_demontage  | DATE               | Oui      | Démontage                                 |
| en_tete         | BOOLEAN            | Non      | Indique si la voie peut être fait en tête |
| nom             | VARCHAR(50) ?      | Oui      | Nom de l'ouverture ?                      |
| ouvreur         | VARCHAR(50) ?      | Oui      | Equipe qui a ouvert la voie/bloc          |
| propriete_id    |  INT               | Non      | Id de la propriété, anciennement profil   |
| style           | VARCH(50)          | Oui      | Style d'une ouverture                     |

### Propriete

Propriétés disponibles pour les ouvertures avec leur code couleur.

| Attribut        | Type               | Nullable | Description                               |
|-----------------|--------------------|----------|-------------------------------------------|
| id              | INT PK AUTO_INCREMENT | Non   | Identifiant                               |
| nom             | VARCHAR(50)         | Non     | Nom de la propriété                       |
| couleur_hex        | CHAR(7)         | Non      | Couleur hexadécimale associée             |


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

Changement de la V3 : suppression Discipline (inutile car Type est dans Ligne) ; suppression clé antidoublon (suggérée par IA).
Unicité sur (utilisateur_id, salle_id, date_seance) pour éviter les doublons.

### Grimpe

Détail d'un des lignes grimpée dans une séance
Grimpe = ligne de pratique du CDC

| Attribut    | Type                | Nullable | Description                 |
|-------------|---------------------|----------|-----------------------------|
| id          | INT PK AUTO_INCREMENT | Non    | Identifiant                 |
| seance_id   | INT FK Seance(id)   | Non      | Séance                      |
| ouverture_id    | INT FK Ligne(id)    | Non  | Ouverture grimpée           |
| montee      | INT                 | Non      | Nombre de montées/essais    |
| top         | INT                 | Non      | Nombre de tops              |
| flash       | BOOLEAN             | Non      | Réussite au premier essai   |
| montee_tete | INT                 | Non      | Nombre de montées/essais (en tête) |
| top_tete    | INT                 | Non      | Nombre de tops (en tête)    |
| flash_tete  | BOOLEAN             | Non      | Réussite au premier essai (en tête) |
| cree_le     | DATETIME            | Non      | Création                    |
| modifie_le  | DATETIME            | Non      | Modification                |

Unicité sur (seance_id, ligne_id).
Stats de montées à 0/false par défaut.

### Suivi

Autorisations accordées à une salle pour consulter les séances d'un utilisateur

| Attribut        | Type                     | Nullable | Description            |
|-----------------|--------------------------|----------|------------------------|
| id              | INT PK AUTO_INCREMENT    | Non      | Identifiant            |
| utilisateur_id  | INT FK Utilisateur(id)   | Non      | Utilisateur suivi      |
| salle_id        | INT FK Salle(id)         | Non      | Salle autorisée        |
| cree_le         | DATETIME                 | Non      | Création autorisation  |

Unicité sur (utilisateur_id, salle_id).

Nouveau
### Contest

Un contest proposé dans une salle ou dans toutes les salles. Il est permanent (sans date de fin) ou évènementiel (avec dates). Les ouvertures concernées sont sélectionnées par plage de cotations.

Entrée API : `GET/POST /contests`, `GET/PUT/DELETE /contests/{id}`

| Attribut           | Type                       | Nullable | Description                                                         |
|--------------------|----------------------------|----------|---------------------------------------------------------------------|
| id                 | INT PK AUTO_INCREMENT      | Non      | Identifiant (API : `id`)                                            |
| nom                | VARCHAR(255)               | Non      | Nom (API : `nom`)                                                   |
| description_courte | VARCHAR(255)               | Oui      | Description courte                                                  |
| description        | TEXT                       | Oui      | Description (API : `description`)                                   |
| salle_id           | INT FK Salle(id)           | Oui      | Nouveau : passe en nullable, null = contest proposé dans toutes les salles (API : `id_salles`) |
| discipline         | VARCHAR(5)                 | Non      | Nouveau : `voie` ou `bloc`, même valeurs que Ouverture.type (API : `type`) |
| format             | VARCHAR(30)                | Oui      | Format du contest                                                   |
| date_debut         | DATE                       | Oui      | Nouveau : passe en DATE et nullable, null = contest permanent (API : `date_debut`) |
| date_fin           | DATE                       | Oui      | Nouveau : passe en DATE et nullable, null = contest permanent (API : `date_fin`) |
| cotation_min       | VARCHAR(50)                | Oui      | Nouveau : cotation minimale des ouvertures concernées (API : `cotation_min`) |
| cotation_max       | VARCHAR(50)                | Oui      | Nouveau : cotation maximale des ouvertures concernées (API : `cotation_max`) |
| cree_par_id        | INT FK Utilisateur(id)     | Oui      | Créateur                                                            |
| contest_initial_id | INT FK Contest(id)         | Oui      | Contest d'origine (contests permanents régénérés)                   |
| visible            | BOOLEAN                    | Non      | Visible par les grimpeurs                                           |
| payant             | BOOLEAN                    | Non      | Inscription payante                                                 |
| par_equipe         | BOOLEAN                    | Non      | Contest par équipe                                                  |
| permanent_actif    | BOOLEAN                    | Non      | Contest permanent actif                                             |
| avec_zone          | BOOLEAN                    | Non      | Comptage des zones                                                  |
| avec_degaines      | BOOLEAN                    | Non      | Comptage des dégaines                                               |
| masquer_cotations  | BOOLEAN                    | Non      | Masquer les cotations                                               |
| trier_par_nom      | BOOLEAN                    | Non      | Trier les ouvertures par nom                                        |
| combine            | BOOLEAN                    | Non      | Contest combiné                                                     |
| max_participants   | INT                        | Oui      | Nombre maximum de participants                                      |

Nouveau : suppression de `permanent`, le statut n'est plus stocké : il se déduit des dates (`date_fin` null = permanent, `date_fin` passée = terminé, sinon en cours).
Nouveau : les ouvertures du contest sont celles de la salle dont la discipline correspond et dont la cotation est comprise entre `cotation_min` et `cotation_max`.

### ContestEquipe

Nouveau : équipe d'un contest par équipe.

| Attribut   | Type                  | Nullable | Description  |
|------------|-----------------------|----------|--------------|
| id         | INT PK AUTO_INCREMENT | Non      | Identifiant  |
| contest_id | INT FK Contest(id)    | Non      | Contest      |
| nom        | VARCHAR(255)          | Non      | Nom          |
| cree_le    | DATETIME              | Non      | Création     |
| modifie_le | DATETIME              | Non      | Modification |

### ContestEquipeMembre

Nouveau : membres d'une équipe de contest.

| Attribut       | Type                       | Nullable | Description |
|----------------|----------------------------|----------|-------------|
| equipe_id      | INT FK ContestEquipe(id)   | Non      | Équipe      |
| utilisateur_id | INT FK Utilisateur(id)     | Non      | Membre      |

Clé primaire (equipe_id, utilisateur_id).

### Classement

Nouveau : classement Alti Ligue, calculé par le serveur (une photo par jour et par discipline).

Entrée API : `GET /classements?type=voie|bloc`

| Attribut       | Type                    | Nullable | Description                                                    |
|----------------|-------------------------|----------|----------------------------------------------------------------|
| id             | INT PK AUTO_INCREMENT   | Non      | Nouveau : Identifiant                                              |
| type           | VARCHAR(5)              | Non      | Nouveau : `voie` ou `bloc` (API : `type`)                          |
| date           | DATE                    | Non      | Nouveau : Date du calcul du classement (API : `date`)              |
| rang           | INT                     | Non      | Nouveau : Rang (API : `rang`)                                      |
| utilisateur_id | INT FK Utilisateur(id)  | Non      | Nouveau : Grimpeur, son nom_utilisateur est renvoyé (API : `pseudo`) |
| salle_id       | INT FK Salle(id)        | Oui      | Nouveau : Salle de rattachement du grimpeur (API : `id_salle`)     |
| score          | INT                     | Non      | Nouveau : Score (API : `score`)                                    |
| top            | INT                     | Non      | Nouveau : Nombre de tops (API : `top`)                             |
| cotation_max   | VARCHAR(50)             | Oui      | Nouveau : Cotation maximale réussie (API : `cotation_max`)         |
| en_progression | BOOLEAN                 | Non      | Nouveau : Progression depuis le dernier classement (API : `en_progression`) |

Nouveau : unicité sur (type, date, utilisateur_id).
Nouveau : `salle_id` est renseigné à partir de la salle favorite de l'utilisateur au moment du calcul.

## Points à clarifier

- Propriétés d'une ouverture.
- Règles de suppression.
- Staff peut gérer une seule salle (attribut) ou plusieurs (table de jointure) ?
- en_tete signifie-t-il "peut être faite en tête" ou "doit l’être" ?
- Direction : accès global autorisé selon ses permissions. 
- Staff : accès limité à sa salle et aux utilisateurs suivis par cette salle. 
- Utilisateur : accès à ses propres séances/grimpes.
- Nouveau : Classement stocké chaque jour (historique) ou calculé à la volée par l'API ?
- Nouveau : `format`, `description_courte`, `payant`, `combine`… ne sont pas encore utilisés par l'API contest : à garder ?

## Hypothèses pour contests et évènements

contest(id (INT), nom (VARCHAR(255)), description_courte (VARCHAR(255)), description (TEXT), #salle_id (INT), discipline (VARCHAR(10)), format (VARCHAR(30)), date_debut (DATETIME), date_fin (DATETIME), #cree_par_id (INT), #contest_initial_id (INT), visible (BOOLEAN), payant (BOOLEAN), par_equipe (BOOLEAN), permanent (BOOLEAN), permanent_actif (BOOLEAN), avec_zone (BOOLEAN), avec_degaines (BOOLEAN), masquer_cotations (BOOLEAN), trier_par_nom (BOOLEAN), combine (BOOLEAN), max_participants (INT))

contest_ouverture(#contest_id (INT), #ouverture_id (INT))

contest_inscription(id (INT), #contest_id (INT), #utilisateur_id (INT), date_inscription (DATETIME), statut (VARCHAR(20)), score_initial (INT))

contest_resultat(id (INT), #contest_id (INT), #utilisateur_id (INT), #ouverture_id (INT), a_top (BOOLEAN), a_zone (BOOLEAN), degaines_atteintes (INT), cree_le (DATETIME))

contest_equipe(id (INT), #contest_id (INT), nom (VARCHAR(255)), cree_le (DATETIME), modifie_le (DATETIME))

contest_equipe_membre(#equipe_id (INT), #utilisateur_id (INT))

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
