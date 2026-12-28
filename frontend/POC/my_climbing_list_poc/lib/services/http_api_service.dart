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

class HttpApiService implements ApiService {
  final ApiClient _client;
  final ApiEvents _events;

  HttpApiService(this._client, this._events);

  // formatter les dates : AAAA-MM-JJ
  String _formaterDate(DateTime date) =>
      date.toIso8601String().split('T').first;

  @override
  Future<void> addSuivi(int salleId) {
    // TODO: implement addSuivi
    throw UnimplementedError();
  }

  @override
  Future<TopContest> addTop(int contestId, int ligneId,
      {bool top = true, bool? zone, int? degaines}) {
    // TODO: implement addTop
    throw UnimplementedError();
  }

  @override
  Future<Grimpe> createGrimpe(int seanceId, GrimpeSaisie grimpe) {
    // TODO: implement createGrimpe
    throw UnimplementedError();
  }

  @override
  Future<Participation> createParticipation(int contestId, int salleId) {
    // TODO: implement createParticipation
    throw UnimplementedError();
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
    _events.notifier(Ressource.seance);
    _events.notifier(Ressource.grimpe);
    return Seance.fromJson(reponse);
  }

  @override
  Future<void> deleteGrimpe(int id) {
    // TODO: implement deleteGrimpe
    throw UnimplementedError();
  }

  @override
  Future<void> deleteParticipation(int contestId, int salleId) {
    // TODO: implement deleteParticipation
    throw UnimplementedError();
  }

  @override
  Future<void> deleteProfil() {
    // TODO: implement deleteProfil
    throw UnimplementedError();
  }

  @override
  Future<void> deleteSeance(int id) async {
    await _client.delete('/seances/$id');
    _events.notifier(Ressource.seance);
    _events.notifier(Ressource.grimpe);
  }

  @override
  Future<List<LigneCarnet>> getCarnet({int? salleId, TypeLigne? type}) {
    // TODO: implement getCarnet
    throw UnimplementedError();
  }

  @override
  Future<List<Classement>> getClassement(TypeLigne type,
      {DateTime? date, int? salleId}) {
    // TODO: implement getClassement
    throw UnimplementedError();
  }

  @override
  Future<Contest?> getContest(int id) {
    // TODO: implement getContest
    throw UnimplementedError();
  }

  @override
  Future<List<Contest>> getContests(
      {int? salleId, TypeLigne? type, StatutContest? statut}) {
    // TODO: implement getContests
    throw UnimplementedError();
  }

  @override
  Future<Grimpe?> getGrimpe(int id) {
    // TODO: implement getGrimpe
    throw UnimplementedError();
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
  Future<Ligne?> getLigne(int id) {
    // TODO: implement getLigne
    throw UnimplementedError();
  }

  @override
  Future<List<Ligne>> getLignes(
      {int? salleId,
      TypeLigne? type,
      StatutLigne statut = StatutLigne.active}) {
    // TODO: implement getLignes
    throw UnimplementedError();
  }

  @override
  Future<List<Ligne>> getLignesContest(int contestId, {int? salleId}) {
    // TODO: implement getLignesContest
    throw UnimplementedError();
  }

  @override
  Future<List<Participation>> getParticipations(int contestId, {int? salleId}) {
    // TODO: implement getParticipations
    throw UnimplementedError();
  }

  @override
  Future<PlanSalle?> getPlanSalle(int salleId) {
    // TODO: implement getPlanSalle
    throw UnimplementedError();
  }

  @override
  Future<User> getProfil() {
    // TODO: implement getProfil
    throw UnimplementedError();
  }

  @override
  Future<List<ProgressionSalle>> getProgressions() {
    // TODO: implement getProgressions
    throw UnimplementedError();
  }

  @override
  Future<List<Propriete>> getProprietes() {
    // TODO: implement getProprietes
    throw UnimplementedError();
  }

  @override
  Future<Salle?> getSalle(int id) async {
    try {
      return Salle.fromJson(await _client.get('/salles/$id'));
    } on ApiException catch (e) {
      if (e.code == 404) {
        return null;
      }
      rethrow; //relance les erreurs pour les afficher dans les viewmodels
    }
  }

  @override
  Future<List<Salle>> getSalles() async {
    final reponse = await _client.get('/salles') as List;
    return [for (final json in reponse) Salle.fromJson(json)];
  }

  @override
  Future<Seance?> getSeance(int id) {
    // TODO: implement getSeance
    throw UnimplementedError();
  }

  @override
  Future<List<Seance>> getSeances(
      {int? salleId, DateTime? du, DateTime? au, bool avecGrimpes = true}) {
    // TODO: implement getSeances
    throw UnimplementedError();
  }

  @override
  Future<List<Suivi>> getSuivis() {
    // TODO: implement getSuivis
    throw UnimplementedError();
  }

  @override
  Future<List<TopContest>> getTops(int contestId, {int? salleId, int? userId}) {
    // TODO: implement getTops
    throw UnimplementedError();
  }

  @override
  Future<void> removeFavori(int salleId) {
    // TODO: implement removeFavori
    throw UnimplementedError();
  }

  @override
  Future<void> removeSuivi(int salleId) {
    // TODO: implement removeSuivi
    throw UnimplementedError();
  }

  @override
  Future<void> removeTop(int contestId, int ligneId) {
    // TODO: implement removeTop
    throw UnimplementedError();
  }

  @override
  Future<void> setFavori(int salleId) async {
    await _client.put('/salles/$salleId/favorite');
    _events.notifier(Ressource.favoris);
  }

  @override
  Future<Grimpe> updateGrimpe(int id, GrimpeSaisie grimpe) {
    // TODO: implement updateGrimpe
    throw UnimplementedError();
  }

  @override
  Future<void> updateMotDePasse(
      {required String actuel, required String nouveau}) {
    // TODO: implement updateMotDePasse
    throw UnimplementedError();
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
  Future<Seance> updateSeance(int id,
      {int? salleId, DateTime? date, List<GrimpeSaisie>? grimpes}) {
    // TODO: implement updateSeance
    throw UnimplementedError();
  }
}
