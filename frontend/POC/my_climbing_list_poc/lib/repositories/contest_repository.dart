import 'package:my_climbing_list_poc/models/classement_model.dart';
import 'package:my_climbing_list_poc/models/contest_model.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/participation_model.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/models/top_contest_model.dart';
import 'package:my_climbing_list_poc/models/user_model.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';

class ContestRepository {
  final ApiService _api;
  ContestRepository(this._api);

  // L'utilisateur connecté, pour retrouver sa participation et ses tops
  Future<User> profil() => _api.getProfil();

  Future<List<Salle>> salles() => _api.getSalles();

  Future<List<Contest>> contests() => _api.getContests();

  Future<Contest?> contest(int id) => _api.getContest(id);

  Future<List<Classement>> classement(TypeLigne type) =>
      _api.getClassement(type);

  // Les lignes d'un contest dans une salle, choisies par le serveur
  Future<List<Ligne>> lignes(Contest c, int salleId) =>
      _api.getLignesContest(c.id, salleId: salleId);

  Future<List<Participation>> participations(Contest c, int salleId) =>
      _api.getParticipations(c.id, salleId: salleId);

  Future<List<TopContest>> tops(Contest c, int salleId) =>
      _api.getTops(c.id, salleId: salleId);

  // Gratuit : inscription acceptée d'office. Payant : validée par le staff.
  Future<Participation> participer(Contest c, int salleId) =>
      _api.createParticipation(c.id, salleId);

  Future<void> marquerTop(Contest c, Ligne l, bool top) async {
    if (top) {
      await _api.addTop(c.id, l.id);
    } else {
      await _api.removeTop(c.id, l.id);
    }
  }
}
