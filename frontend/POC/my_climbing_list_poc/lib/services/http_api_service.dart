import 'package:flutter/foundation.dart';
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
import 'package:my_climbing_list_poc/services/api_client.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_exception.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';
import 'package:my_climbing_list_poc/services/plan_svg_parser.dart';

/// Données de l'application lues et modifiées par l'API.
///
/// Après chaque modification réussie, les écrans concernés sont prévenus par
/// ApiEvents.
class HttpApiService implements ApiService {
  final ApiClient _client;
  final ApiEvents _events;

  HttpApiService(this._client, this._events);

  @override
  Future<User> getProfil() async {
    final reponse = await _client.get('/me');
    return User.fromJson(reponse);
  }

  @override
  Future<User> updateProfil({
    String? email,
    String? nomUtilisateur,
    String? nom,
    String? prenom,
    String? genre,
    String? langue,
  }) async {
    final reponse = await _client.patch('/me', {
      if (email != null) 'email': email,
      if (nomUtilisateur != null) 'nom_utilisateur': nomUtilisateur,
      if (nom != null) 'nom': nom,
      if (prenom != null) 'prenom': prenom,
      if (genre != null) 'genre': genre,
      if (langue != null) 'langue': langue,
    });
    _events.notifier(Ressource.users);
    return User.fromJson(reponse);
  }

  @override
  Future<void> updateMotDePasse({
    required String actuel,
    required String nouveau,
  }) async {
    await _client.patch('/me', {
      'mot_de_passe_actuel': actuel,
      'nouveau_mot_de_passe': nouveau,
    });
  }

  @override
  Future<void> deleteProfil() => _client.delete('/me');

  @override
  Future<List<ProgressionSalle>> getProgressions() async {
    final reponse = await _client.get('/me/progressions') as List;
    return [for (final json in reponse) ProgressionSalle.fromJson(json)];
  }

  @override
  Future<List<LigneCarnet>> getCarnet({int? salleId, TypeLigne? type}) async {
    final reponse = await _client.get('/me/lignes', filtres: {
      if (salleId != null) 'salle': '$salleId',
      if (type != null) 'type': type.name,
    }) as List;
    return [for (final json in reponse) LigneCarnet.fromJson(json)];
  }

  @override
  Future<List<Salle>> getSalles() async {
    final reponse = await _client.get('/salles') as List;
    return [for (final json in reponse) Salle.fromJson(json)];
  }

  @override
  Future<Salle?> getSalle(int id) async {
    final reponse = await _lireUn('/salles/$id');
    return reponse == null ? null : Salle.fromJson(reponse);
  }

  @override
  Future<PlanSalle?> getPlanSalle(int salleId) async {
    final String svg;
    try {
      svg = await _client.getTexte('/salles/$salleId/plan');
    } on ApiException catch (e) {
      if (e.code == 404) return null;
      rethrow;
    }
    // parsing XML d'environ 100 ko : hors du thread UI
    return compute(PlanSvgParser.parser, svg);
  }

  @override
  Future<void> setFavori(int salleId) async {
    await _client.put('/salles/$salleId/favorite');
    _events.notifier(Ressource.favoris);
  }

  @override
  Future<void> removeFavori(int salleId) async {
    await _client.delete('/salles/$salleId/favorite');
    _events.notifier(Ressource.favoris);
  }

  @override
  Future<List<Suivi>> getSuivis() async {
    final reponse = await _client.get('/me/suivis') as List;
    return [for (final json in reponse) Suivi.fromJson(json)];
  }

  @override
  Future<void> addSuivi(int salleId) async {
    await _client.put('/salles/$salleId/suivi');
    _events.notifier(Ressource.suivis);
  }

  @override
  Future<void> removeSuivi(int salleId) async {
    await _client.delete('/salles/$salleId/suivi');
    _events.notifier(Ressource.suivis);
  }

  @override
  Future<List<Ligne>> getLignes({
    int? salleId,
    TypeLigne? type,
    StatutLigne statut = StatutLigne.active,
  }) async {
    final reponse = await _client.get('/lignes', filtres: {
      if (salleId != null) 'salle': '$salleId',
      if (type != null) 'type': type.name,
      'statut': statut.valeur,
    }) as List;
    return [for (final json in reponse) _ligne(json)];
  }

  @override
  Future<Ligne?> getLigne(int id) async {
    final reponse = await _lireUn('/lignes/$id');
    return reponse == null ? null : _ligne(reponse);
  }

  @override
  Future<List<Propriete>> getProprietes() async {
    final reponse = await _client.get('/proprietes') as List;
    return [for (final json in reponse) Propriete.fromJson(json)];
  }

  @override
  Future<List<Seance>> getSeances({
    int? salleId,
    DateTime? du,
    DateTime? au,
    bool avecGrimpes = true,
  }) async {
    final reponse = await _client.get('/seances', filtres: {
      if (salleId != null) 'salle': '$salleId',
      if (du != null) 'from': _formaterDate(du),
      if (au != null) 'to': _formaterDate(au),
      if (!avecGrimpes) 'grimpes': '0',
    }) as List;
    return [for (final json in reponse) Seance.fromJson(json)];
  }

  @override
  Future<Seance?> getSeance(int id) async {
    final reponse = await _lireUn('/seances/$id');
    return reponse == null ? null : Seance.fromJson(reponse);
  }

  @override
  Future<Seance> createSeance({
    int? salleId,
    DateTime? date,
    required List<GrimpeSaisie> grimpes,
  }) async {
    final reponse = await _client.post('/seances', {
      if (salleId != null) 'salle_id': salleId,
      if (date != null) 'date': _formaterDate(date),
      'grimpes': [for (final grimpe in grimpes) grimpe.toJson()],
    });
    _notifierSeances();
    return Seance.fromJson(reponse);
  }

  @override
  Future<Seance> updateSeance(
    int id, {
    int? salleId,
    DateTime? date,
    List<GrimpeSaisie>? grimpes,
  }) async {
    final reponse = await _client.patch('/seances/$id', {
      if (salleId != null) 'salle_id': salleId,
      if (date != null) 'date': _formaterDate(date),
      if (grimpes != null)
        'grimpes': [for (final grimpe in grimpes) grimpe.toJson()],
    });
    _notifierSeances();
    return Seance.fromJson(reponse);
  }

  @override
  Future<void> deleteSeance(int id) async {
    await _client.delete('/seances/$id');
    _notifierSeances();
  }

  @override
  Future<List<Grimpe>> getGrimpes({int? seanceId, int? ligneId}) async {
    final reponse = await _client.get('/grimpes', filtres: {
      if (seanceId != null) 'seance': '$seanceId',
      if (ligneId != null) 'ligne': '$ligneId',
    }) as List;
    return [for (final json in reponse) Grimpe.fromJson(json)];
  }

  @override
  Future<Grimpe?> getGrimpe(int id) async {
    final reponse = await _lireUn('/grimpes/$id');
    return reponse == null ? null : Grimpe.fromJson(reponse);
  }

  @override
  Future<Grimpe> createGrimpe(int seanceId, GrimpeSaisie grimpe) async {
    final reponse =
        await _client.post('/seances/$seanceId/grimpes', grimpe.toJson());
    _events.notifier(Ressource.grimpe);
    return Grimpe.fromJson(reponse);
  }

  @override
  Future<Grimpe> updateGrimpe(int id, GrimpeSaisie grimpe) async {
    final reponse = await _client.put('/grimpes/$id', grimpe.toJson());
    _events.notifier(Ressource.grimpe);
    return Grimpe.fromJson(reponse);
  }

  @override
  Future<void> deleteGrimpe(int id) async {
    await _client.delete('/grimpes/$id');
    _events.notifier(Ressource.grimpe);
  }

  @override
  Future<List<Contest>> getContests({
    int? salleId,
    TypeLigne? type,
    StatutContest? statut,
  }) async {
    final reponse = await _client.get('/contests', filtres: {
      if (salleId != null) 'salle': '$salleId',
      if (type != null) 'type': type.name,
      if (statut != null) 'statut': statut.valeur,
    }) as List;
    return [for (final json in reponse) Contest.fromJson(json)];
  }

  @override
  Future<Contest?> getContest(int id) async {
    final reponse = await _lireUn('/contests/$id');
    return reponse == null ? null : Contest.fromJson(reponse);
  }

  @override
  Future<List<Ligne>> getLignesContest(int contestId, {int? salleId}) async {
    final reponse = await _client.get('/contests/$contestId/lignes', filtres: {
      if (salleId != null) 'salle': '$salleId',
    }) as List;
    return [for (final json in reponse) _ligne(json)];
  }

  @override
  Future<List<Participation>> getParticipations(
    int contestId, {
    int? salleId,
  }) async {
    final reponse =
        await _client.get('/contests/$contestId/participations', filtres: {
      if (salleId != null) 'salle': '$salleId',
    }) as List;
    return [for (final json in reponse) Participation.fromJson(json)];
  }

  @override
  Future<Participation> createParticipation(int contestId, int salleId) async {
    final reponse = await _client.post(
      '/contests/$contestId/participations',
      {'salle_id': salleId},
    );
    _events.notifier(Ressource.participations);
    return Participation.fromJson(reponse);
  }

  @override
  Future<void> deleteParticipation(int contestId, int salleId) async {
    await _client.delete('/contests/$contestId/participations/$salleId');
    _events.notifier(Ressource.participations);
  }

  @override
  Future<List<TopContest>> getTops(
    int contestId, {
    int? salleId,
    int? userId,
  }) async {
    final reponse = await _client.get('/contests/$contestId/tops', filtres: {
      if (salleId != null) 'salle': '$salleId',
      if (userId != null) 'user': '$userId',
    }) as List;
    return [for (final json in reponse) TopContest.fromJson(json)];
  }

  @override
  Future<TopContest> addTop(
    int contestId,
    int ligneId, {
    bool top = true,
    bool? zone,
    int? degaines,
  }) async {
    final reponse = await _client.post('/contests/$contestId/tops', {
      'ligne_id': ligneId,
      'top': top,
      if (zone != null) 'zone': zone,
      if (degaines != null) 'degaines': degaines,
    });
    _events.notifier(Ressource.tops);
    return TopContest.fromJson(reponse);
  }

  @override
  Future<void> removeTop(int contestId, int ligneId) async {
    await _client.delete('/contests/$contestId/tops/$ligneId');
    _events.notifier(Ressource.tops);
  }

  @override
  Future<List<Classement>> getClassement(
    TypeLigne type, {
    DateTime? date,
    int? salleId,
  }) async {
    final reponse = await _client.get('/classements', filtres: {
      'type': type.name,
      if (date != null) 'date': _formaterDate(date),
      if (salleId != null) 'salle': '$salleId',
    }) as List;
    return [for (final json in reponse) Classement.fromJson(json)];
  }

  // null si l'élément n'existe pas ; les autres erreurs vont aux viewmodels
  Future<dynamic> _lireUn(String chemin) async {
    try {
      return await _client.get(chemin);
    } on ApiException catch (e) {
      if (e.code == 404) return null;
      rethrow;
    }
  }

  Ligne _ligne(Map<String, dynamic> json) =>
      Ligne.fromJson(json, propriete: Propriete.fromJson(json['propriete']));

  void _notifierSeances() {
    _events.notifier(Ressource.seance);
    _events.notifier(Ressource.grimpe);
  }

  // rendre date au format AAAA-MM-JJ
  String _formaterDate(DateTime date) =>
      date.toIso8601String().split('T').first;
}
