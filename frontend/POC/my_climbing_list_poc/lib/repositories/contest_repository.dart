import 'package:my_climbing_list_poc/models/classement_model.dart';
import 'package:my_climbing_list_poc/models/contest_model.dart';
import 'package:my_climbing_list_poc/models/cotation.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/participation_model.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/models/top_contest_model.dart';
import 'package:my_climbing_list_poc/models/user_model.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';

class ContestRepository {
  final ApiService _api;
  ContestRepository(this._api);

  Future<List<Salle>> salles() => _api.getSalles();

  Future<List<Contest>> contests() => _api.getContests();

  Future<Contest?> contest(int id) => _api.getContest(id);

  Future<List<User>> users() => _api.getUsers();

  Future<List<Classement>> classement(TypeLigne type) =>
      _api.getClassement(type);

  // Les lignes d'un contest dans une salle
  Future<List<Ligne>> lignes(Contest c, int salleId) async {
    final lignes = await _api.getLignes(salleId: salleId);
    return lignes.where((l) {
      if (l.type != c.type.name) return false;
      if (!c.permanent) return c.idLignes.contains(l.id);
      final niveau = niveauCotation(l.cotation);
      return niveau >= niveauCotation(c.cotationMin!) &&
          niveau <= niveauCotation(c.cotationMax!);
    }).toList();
  }

  Future<List<Participation>> participations(Contest c, int salleId) =>
      _api.getParticipations(c.id, salleId);

  Future<List<TopContest>> tops(Contest c, int salleId) =>
      _api.getTops(c.id, salleId);

  // Gratuit : inscription acceptée d'office. Payant : validée par le staff.
  Future<Participation> participer(Contest c, int salleId) =>
      _api.createParticipation(Participation(
        idContest: c.id,
        idUser: idUtilisateurCourant,
        idSalle: salleId,
        statut: c.payant
            ? StatutParticipation.enAttente
            : StatutParticipation.valide,
      ));

  Future<void> marquerTop(Contest c, int salleId, Ligne l, bool top) {
    final t = TopContest(
        idContest: c.id,
        idUser: idUtilisateurCourant,
        idSalle: salleId,
        idLigne: l.id);
    return top ? _api.addTop(t) : _api.removeTop(t);
  }
}
