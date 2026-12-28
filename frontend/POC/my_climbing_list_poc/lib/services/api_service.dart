import 'package:my_climbing_list_poc/models/classement_model.dart';
import 'package:my_climbing_list_poc/models/contest_model.dart';
import 'package:my_climbing_list_poc/models/grimpe_model.dart';
import 'package:my_climbing_list_poc/models/ligne_carnet_model.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/participation_model.dart';
import 'package:my_climbing_list_poc/models/plan_salle_model.dart';
import 'package:my_climbing_list_poc/models/progression_model.dart';
import 'package:my_climbing_list_poc/models/propriete_model.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/models/seance_model.dart';
import 'package:my_climbing_list_poc/models/suivi_model.dart';
import 'package:my_climbing_list_poc/models/top_contest_model.dart';
import 'package:my_climbing_list_poc/models/user_model.dart';

// TODO(auth): à supprimer quand les viewmodels liront l'utilisateur de
// SessionController.
const int idUtilisateurCourant = 1;

/// Données de l'application, d'après docs/backend/conception-api-v2.md.
///
/// L'utilisateur n'est jamais passé en paramètre : l'API le déduit du jeton.
/// La connexion et l'inscription sont dans AuthService.
///
/// Un filtre null n'est pas appliqué. Les méthodes qui lisent un seul élément
/// renvoient null s'il n'existe pas ; toute autre erreur lève une ApiException.
abstract class ApiService {
  // ---------- Profil ----------

  // GET /me
  Future<User> getProfil();

  // PATCH /me : seuls les champs non null sont modifiés
  Future<User> updateProfil({
    String? email,
    String? nomUtilisateur,
    String? nom,
    String? prenom,
    String? genre,
    String? langue,
  });

  // PATCH /me
  Future<void> updateMotDePasse({
    required String actuel,
    required String nouveau,
  });

  // DELETE /me : le compte est désactivé
  Future<void> deleteProfil();

  // GET /me/progressions : une salle sans ligne active peut être absente
  Future<List<ProgressionSalle>> getProgressions();

  // GET /me/lignes?salle=&type=
  Future<List<LigneCarnet>> getCarnet({int? salleId, TypeLigne? type});

  // ---------- Salles ----------

  // GET /salles
  Future<List<Salle>> getSalles();

  // GET /salles/{id}
  Future<Salle?> getSalle(int id);

  // GET /salles/{id}/plan : null si la salle n'a pas de plan, lève une
  // exception si le plan est invalide
  Future<PlanSalle?> getPlanSalle(int salleId);

  // PUT /salles/{id}/favorite : remplace l'ancienne favorite, qui se lit dans
  // le salleFavoriteId du profil
  Future<void> setFavori(int salleId);

  // DELETE /salles/{id}/favorite
  Future<void> removeFavori(int salleId);

  // ---------- Suivis : salles avec lesquelles on partage ses séances ----------

  // GET /me/suivis
  Future<List<Suivi>> getSuivis();

  // PUT /salles/{id}/suivi
  Future<void> addSuivi(int salleId);

  // DELETE /salles/{id}/suivi
  Future<void> removeSuivi(int salleId);

  // ---------- Lignes ----------

  // GET /lignes?salle=&type=&statut= : utiliser StatutLigne.toutes pour
  // retrouver les lignes d'anciennes séances
  Future<List<Ligne>> getLignes({
    int? salleId,
    TypeLigne? type,
    StatutLigne statut = StatutLigne.active,
  });

  // GET /lignes/{id}
  Future<Ligne?> getLigne(int id);

  // GET /proprietes
  Future<List<Propriete>> getProprietes();

  // ---------- Séances ----------

  // GET /seances?salle=&from=&to=&grimpes=
  Future<List<Seance>> getSeances({
    int? salleId,
    DateTime? du,
    DateTime? au,
    bool avecGrimpes = true,
  });

  // GET /seances/{id}
  Future<Seance?> getSeance(int id);

  // POST /seances : la séance et ses grimpes en un seul appel.
  // Sans salleId, la salle est celle de la première grimpe ; sans date, c'est
  // aujourd'hui. Erreur 409 s'il y a déjà une séance ce jour-là dans la salle.
  Future<Seance> createSeance({
    int? salleId,
    DateTime? date,
    required List<GrimpeSaisie> grimpes,
  });

  // PATCH /seances/{id} : si grimpes est fourni, il remplace toutes les grimpes
  Future<Seance> updateSeance(
    int id, {
    int? salleId,
    DateTime? date,
    List<GrimpeSaisie>? grimpes,
  });

  // DELETE /seances/{id} : supprime aussi ses grimpes
  Future<void> deleteSeance(int id);

  // ---------- Grimpes ----------

  // GET /grimpes?seance=&ligne=
  Future<List<Grimpe>> getGrimpes({int? seanceId, int? ligneId});

  // GET /grimpes/{id}
  Future<Grimpe?> getGrimpe(int id);

  // POST /seances/{id}/grimpes
  Future<Grimpe> createGrimpe(int seanceId, GrimpeSaisie grimpe);

  // PUT /grimpes/{id}
  Future<Grimpe> updateGrimpe(int id, GrimpeSaisie grimpe);

  // DELETE /grimpes/{id}
  Future<void> deleteGrimpe(int id);

  // ---------- Contests ----------

  // GET /contests?salle=&type=&statut=
  Future<List<Contest>> getContests({
    int? salleId,
    TypeLigne? type,
    StatutContest? statut,
  });

  // GET /contests/{id}
  Future<Contest?> getContest(int id);

  // GET /contests/{id}/lignes?salle= : lignes qui comptent pour le contest
  Future<List<Ligne>> getLignesContest(int contestId, {int? salleId});

  // GET /contests/{id}/participations?salle=
  Future<List<Participation>> getParticipations(int contestId, {int? salleId});

  // POST /contests/{id}/participations : en attente si le contest est payant
  Future<Participation> createParticipation(int contestId, int salleId);

  // DELETE /contests/{id}/participations/{salleId}
  Future<void> deleteParticipation(int contestId, int salleId);

  // GET /contests/{id}/tops?salle=&user=
  Future<List<TopContest>> getTops(int contestId, {int? salleId, int? userId});

  // POST /contests/{id}/tops : top à false pour une zone sans top
  Future<TopContest> addTop(
    int contestId,
    int ligneId, {
    bool top = true,
    bool? zone,
    int? degaines,
  });

  // DELETE /contests/{id}/tops/{ligneId}
  Future<void> removeTop(int contestId, int ligneId);

  // GET /classements?type=&date=&salle= : le plus récent si date est null
  Future<List<Classement>> getClassement(
    TypeLigne type, {
    DateTime? date,
    int? salleId,
  });
}
