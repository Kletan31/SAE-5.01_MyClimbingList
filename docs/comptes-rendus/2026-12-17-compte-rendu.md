# Compte-rendu de réunion — My Climbing List (MCL)
 
**Participants :** Fabrice PELLEAU, Ethan JOUSSEIN, Rayan SABOUN, Axel MOYANO et Eliot OLIVENCIA
 
**Absents :** Aucun
 
**Sujet :** Point sur l'avancement du backend et du frontend, réponses aux questions de conception et suite du projet
 
**Date :** 17/12/2026, de 11h50 à 12h50
 
**Lieu :** Bureau de Fabrice
 
---
 
## 1. Point sur l'avancement
 
### Backend
 
- La base de données, le back-office et l'API sont bientôt terminés.
- Il reste à gérer les **contests**.
- Il reste à écrire les **fixtures**.
 
### Frontend
 
- La démonstration est quasiment complète.
- Il reste à **brancher le frontend à l'API**.
 
---
 
## 2. Point sur l'implication d'Eliot
 
- Eliot doit faire preuve d'initiative dans la suite du projet.
- À défaut, il ne sera pas considéré comme acteur du projet lors de la notation.
- Compte tenu de l'avancement du projet, sa notation sera de toute façon déjà pénalisée.
 
---
 
## 3. Questions et décisions
 
### Back-office et droits d'accès
 
- **Le back-office peut-il être disponible en plusieurs langues ?**
  Non prioritaire, mais ce serait un plus.
- **Le Staff a-t-il accès à tous les utilisateurs, ou uniquement à sa salle et aux séances des utilisateurs qui ont accepté de les partager ?**
  L'option la plus restrictive est préférée : le Staff ne voit que sa salle et les séances des utilisateurs ayant accepté de partager leurs séances avec elle.
  Cependant, après réflexion, ce ne serait pas gênant qu'ils aient les informations des utilisateurs.
- **Un membre du Staff peut-il être en charge de plusieurs salles ?**
  Oui.
 
### Statistiques
 
- Comparaison de statistiques globales : la priorité va aux **statistiques d'usage de l'application**.
 
### Filtres et projets
 
- **Filtres TÊTE / FLASH : que doit-on afficher si les deux sont cochés ?**
  Deux options : afficher les voies faites en TÊTE et en FLASH en même temps, ou celles faites en FLASH puis en TÊTE. Rien n'est tranché, mais la seconde option semble préférable.
- **Une voie réussie en moulinette mais faisable en tête doit-elle passer en « Projet » ?**
  Piste potentiellement intéressante, à étudier.
- **Que signifie `en_tete` : « peut être faite en tête » ou « doit l'être » ?**
  Elle **peut** être faite en tête.
 
### Images
 
- Le nom du fichier image est enregistré dans la salle.
- L'image est stockée sur le serveur du back (l'URL de base est gérée via une constante, `SETURL`).
 
### Suppression et statuts
 
- **Quelles règles de suppression ?**
  Une ouverture n'est jamais supprimée : elle passe au statut "démontée".
  Pour les utilisateurs, piste envisagée : un statut ("désinscrit", et ensuite anonymisé).
 
### Import des voies
 
- **Comment alimenter la base avec les voies à partir du fichier d'import (actuellement un CSV) ?**
  Deux pistes :
  - une routine PHP ;
  - une technique SQL : chargement du fichier d'import, puis `MERGE`.
 
### Frontend et application mobile
 
- Le frontend doit gérer les **voies démontées**.
- L'affichage est à mettre en fonction de la **corde** (corde = relais), selon que la voie se fait en tête ou non.
- Vérifier la version d'iPhone (iOS) la plus basse à prendre en charge, afin de disposer d'un appareil réel pour les tests.
 
### Infrastructure
 
- **Docker** : pas forcément nécessaire.
- Un serveur doit être mis à disposition pour tester le backend.
 
---
 
## 4. Remarques issues d'échanges précédents (hors réunion)
 
- Se protéger des failles **IDOR**.
- Examiner le script d'import des voies (pas encore disponible).
- Réfléchir à la manière de gérer l'historique des voies (webservice).
- Renouveler le jeton JWT à chaque fois qu'il est renvoyé.
 
---
 
## 5. Échéances
 
- **Prochaine réunion** : lundi 4/01 à 9h30, au bureau de Fabrice.
