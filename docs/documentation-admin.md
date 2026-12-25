# Documentation administrateur – MyClimbingList
 
*Dernière mise à jour : 25/11/2026 – Version : 0.1*
 
Cette documentation s'adresse à la personne responsable de l'installation de MCL et de son bon fonctionnement.
 
## 1. Installation
 
### 1.1 Backend (API et backoffice)
 
#### Pré-requis
 
| Élément | Version |
|---|---|
| PHP | 8.4 (avec les extensions requises par Symfony et `pdo_mysql`) |
| Composer | 2.x |
| MySQL | 8.x |
| OpenSSL | Nécessaire pour générer les clés JWT |
| Symfony CLI | Optionnel, pour le serveur de développement |
 
#### Processus d'installation
 
1. Récupérer le code et se placer dans le dossier du backend :
```bash
git clone <URL_DU_DEPOT>
cd <DEPOT>/backend
```
2. Installer les dépendances :
```bash
composer install
```
3. Configurer l'environnement : copier `.env` vers `.env.local` et renseigner au minimum la connexion à la base
   (`DATABASE_URL`) et les paramètres JWT.
```
DATABASE_URL="mysql://UTILISATEUR:MOT_DE_PASSE@127.0.0.1:3306/NOM_BASE?serverVersion=8.0"
```
4. Générer les clés JWT :
```bash
php bin/console lexik:jwt:generate-keypair
```
5. Créer la base et appliquer les migrations (la base est entièrement reconstruite à partir des migrations) :
```bash
php bin/console doctrine:database:create
php bin/console doctrine:migrations:migrate
```
   **En développement uniquement**, des données de démonstration peuvent être chargées à la place (salles réelles
   d'Altissimo avec images et plans, ouvertures, grimpeurs, séances, contests, classement) :
```bash
composer db:reset      # supprime et recrée la base, applique les migrations puis charge les données
composer db:fixtures   # recharge seulement les données (la base doit déjà exister)
composer db:test       # crée ou met à jour la base de test (myclimbinglist_test), qui reste vide
```
   Tous les comptes de démonstration ont le mot de passe `mcl2026` :

   | Compte | Rôle |
   |---|---|
   | `direction@mcl.test` | Direction (accès complet au backoffice) |
   | `staff.toulouse@mcl.test` | Staff de Montaudran, Albi, Saint-Martin et Portet |
   | `staff.montpellier@mcl.test`, `staff.metz@mcl.test`, `staff.sud@mcl.test`, `staff.ouest@mcl.test`, `staff.lisboa@mcl.test` | Staff des autres salles |
   | `lea@example.com` (et les autres comptes du front) | Grimpeur |

6. Créer le compte administrateur du backoffice (inutile si les données de démonstration sont chargées) :
```bash
php bin/console app:creer-admin
```
7. Démarrer le serveur :
```bash
symfony serve
```
   En production, configurer un serveur web (Apache ou Nginx) pointant vers `back/public/`.
 
#### Vérifier que l'installation est réussie
 
| Vérification | Résultat attendu |
|---|---|
| `GET /api/salles` | Code 200 et un tableau JSON |
| Page `/admin` | Page de connexion du backoffice, connexion possible avec le compte créé à l'étape 6 |
| `php bin/phpunit` | Tests au vert (voir le [cahier de recette](./cahier-de-recette.md)) |
 
### 1.2 Application mobile (Flutter)
 
> **À compléter (Front)**
 
#### Pré-requis
 
> Version de Flutter, SDK Android / Xcode, etc.
 
#### Processus d'installation et de build
 
> Installation des dépendances, configuration de l'URL de l'API, build Android et iOS.
 
#### Publication sur les stores
 
> Étapes de publication (comptes développeur, signature, soumission).
 
#### Vérifier que l'installation est réussie
 
> Comment s'assurer que l'application se connecte bien à l'API.
 
## 2. Bon fonctionnement
 
### 2.1 Rôle de l'administrateur
 
| Rôle | Responsabilités |
|---|---|
| Administrateur | Installer et mettre à jour l'application, créer les comptes du backoffice, surveiller le bon fonctionnement |
| Direction | Accès à l'ensemble des données depuis le backoffice |
| Staff | Accès à ses salles (une ou plusieurs) et aux séances des grimpeurs qui les ont partagées avec elles |

Ce périmètre suit le CR du 2026-12-17. Il est appliqué côté serveur (`App\Admin\PerimetreSalles`) : un membre du staff ne peut pas ouvrir une donnée hors de ses salles, même en tapant son URL à la main (réponse 403).

### 2.2 Utilisation du backoffice

Le backoffice (EasyAdmin) est accessible sous `/admin`, après connexion sur `/login`. Droits par section :

| Section | Direction | Staff |
|---|---|---|
| Tableau de bord | Toutes les salles | Ses salles |
| Salles | Tout | Consulter et modifier ses salles |
| Ouvertures | Tout (jamais de suppression : statut « démontée ») | Ses salles, création et modification |
| Propriétés | Tout | Consultation |
| Utilisateurs | Tout, y compris les rôles et les salles gérées | Consultation |
| Séances, grimpes | Tout | Consultation des séances partagées avec ses salles |
| Partages de séances (suivis) | Tout | Consultation pour ses salles |
| Contests | Tout, y compris les contests communs à toutes les salles | Contests de ses salles ; il voit les contests communs sans pouvoir les modifier |
| Inscriptions | Tout | Ses salles (validation des contests payants) |

**Créer un compte staff** : *Utilisateurs* → *Créer*, cocher le rôle *Staff* et choisir les *Salles gérées*. Un compte staff sans salle ne voit aucune donnée.

**Langue et apparence** : le menu ⚙ en haut à droite permet de choisir la langue (français, anglais, espagnol, portugais) et le mode clair / sombre. Par défaut, la langue est celle du profil de l'utilisateur et le mode suit le réglage du système. Les traductions sont dans `backend/translations/messages.<langue>.yaml` ; les quatre fichiers doivent garder les mêmes clés (un test le vérifie).

**Thème** : les couleurs d'Altissimo sont définies dans `backend/public/admin/altissimo.css`.

### 2.3 Mises à jour
 
1. Récupérer la nouvelle version du code (`git pull` ou nouvelle release).
2. Mettre à jour les dépendances : `composer install`.
3. Appliquer les nouvelles migrations : `php bin/console doctrine:migrations:migrate`.
4. Vider le cache : `php bin/console cache:clear`.

**Tâche planifiée** : le classement Alti Ligue est calculé une fois par jour. Sur le serveur, ajouter une tâche cron, par exemple à 3h :
```
0 3 * * * cd /chemin/vers/backend && php bin/console app:classement:calculer --env=prod
```
> À compléter : procédure de mise à jour de l'application mobile (**Front**).
 
### 2.4 Sauvegardes
 
> À compléter : fréquence et méthode de sauvegarde de la base MySQL, et procédure de restauration.
 
### 2.5 Surveillance
 
> À compléter : journaux à consulter (`back/var/log/`), indicateurs à surveiller.
 
## 3. En cas de panne
 
| Symptôme | Cause probable | Action |
|---|---|---|
| L'API répond 401 pour tous les utilisateurs | Clés JWT absentes ou modifiées, jetons expirés | Vérifier la présence des clés, régénérer si besoin (les utilisateurs devront se reconnecter) |
| L'API répond 500 | Erreur applicative ou base inaccessible | Consulter `back/var/log/`, vérifier la connexion à la base |
| Erreur de connexion à la base | `DATABASE_URL` incorrecte ou MySQL arrêté | Vérifier la configuration et l'état du service MySQL |
| Tables ou colonnes manquantes | Migrations non appliquées | Lancer `php bin/console doctrine:migrations:migrate` |
| Connexion au backoffice impossible | Compte administrateur absent | Recréer le compte avec `php bin/console app:creer-admin` |
| *Symptôme côté application mobile* | | **À compléter (Front)** |
 
> À compléter : contacts de l'équipe et du client (Altissimo) en cas d'incident.
 
