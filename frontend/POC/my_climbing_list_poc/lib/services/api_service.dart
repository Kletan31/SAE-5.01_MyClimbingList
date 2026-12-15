import 'package:my_climbing_list_poc/models/classement_model.dart';
import 'package:my_climbing_list_poc/models/contest_model.dart';
import 'package:my_climbing_list_poc/models/grimpe_model.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/participation_model.dart';
import 'package:my_climbing_list_poc/models/top_contest_model.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/models/seance_model.dart';
import 'package:my_climbing_list_poc/models/suivi_model.dart';
import 'package:my_climbing_list_poc/models/user_model.dart';

// POC : pas d'authentification, on prend l'utilisateur 1.
// TODO(auth): remplacer par l'id de l'utilisateur connecté.
const int idUtilisateurCourant = 1;

abstract class ApiService {
  // Salles : GET/POST /salles, GET/PUT/DELETE /salles/{id}
  Future<List<Salle>> getSalles();
  Future<Salle?> getSalle(int id);
  Future<Salle> createSalle(Salle salle);
  Future<Salle> updateSalle(Salle salle);
  Future<void> deleteSalle(int id);

  // Lignes
  Future<List<Ligne>> getLignes({int? salleId, int? userId});
  Future<Ligne?> getLigne(int id);
  Future<Ligne> createLigne(Ligne ligne);
  Future<Ligne> updateLigne(Ligne ligne);
  Future<void> deleteLigne(int id);

  // Users
  Future<List<User>> getUsers();
  Future<User?> getUser(int id);
  Future<User> createUser(User user);
  Future<User> updateUser(User user);
  Future<void> deleteUser(int id);

  // Suivis
  Future<List<Suivi>> getSuivis(int userId);
  Future<void> addSuivi(Suivi suivi);
  Future<void> removeSuivi(Suivi suivi);

  // Contests
  Future<List<Contest>> getContests();
  Future<Contest?> getContest(int id);
  Future<Contest> createContest(Contest contest);
  Future<Contest> updateContest(Contest contest);
  Future<void> deleteContest(int id);

  // Participations : GET/POST /contests/{id}/participations?salle=
  Future<List<Participation>> getParticipations(int contestId, int salleId);
  Future<Participation> createParticipation(Participation participation);

  // Tops d'un contest : GET/POST/DELETE /contests/{id}/tops?salle=
  Future<List<TopContest>> getTops(int contestId, int salleId);
  Future<void> addTop(TopContest top);
  Future<void> removeTop(TopContest top);

  // Classement Alti Ligue : GET /classements?type=voie|bloc
  Future<List<Classement>> getClassement(TypeLigne type);

  // Séances
  Future<List<Seance>> getSeances({int? userId});
  Future<Seance?> getSeance(int id);
  Future<Seance> createSeance(Seance seance);
  Future<Seance> updateSeance(Seance seance);
  Future<void> deleteSeance(int id);

  // Grimpes
  Future<List<Grimpe>> getGrimpes({int? seanceId, int? ligneId});
  Future<Grimpe?> getGrimpe(int id);
  Future<Grimpe> createGrimpe(Grimpe grimpe);
  Future<Grimpe> updateGrimpe(Grimpe grimpe);
  Future<void> deleteGrimpe(int id);
}
