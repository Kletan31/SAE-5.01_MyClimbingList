import 'package:flutter/foundation.dart';
import 'package:my_climbing_list_poc/models/classement_model.dart';
import 'package:my_climbing_list_poc/models/contest_model.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/repositories/contest_repository.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';

enum OngletContest { permanent, evenement, resultats }

// Grille des salles et page d'une salle
class ContestViewModel extends ChangeNotifier {
  final ContestRepository _repo;
  late final void Function() _desabonner;
  bool _disposed = false;

  ContestViewModel(this._repo, ApiEvents events) {
    _desabonner =
        events.ecouter({Ressource.contests, Ressource.salles}, charger);
  }

  bool chargement = true;
  String? erreur;
  List<Salle> _salles = [];
  List<Contest> _contests = [];
  OngletContest onglet = OngletContest.permanent;

  Future<void> charger() async {
    try {
      _salles = await _repo.salles();
      _contests = await _repo.contests();
      erreur = null;
    } catch (e) {
      erreur = e.toString();
    }
    if (_disposed) return;
    chargement = false;
    notifyListeners();
  }

  int nbEnCours(int salleId) {
    final jour = DateTime.now();
    return _contests
        .where((c) => c.dansSalle(salleId) && c.enCours(jour))
        .length;
  }

  // Les salles ayant un contest en cours passent en premier
  List<Salle> get salles => [
        ..._salles.where((s) => nbEnCours(s.id) > 0),
        ..._salles.where((s) => nbEnCours(s.id) == 0),
      ];

  List<Contest> contestsDe(int salleId) {
    final jour = DateTime.now();
    final liste = _contests.where((c) {
      if (!c.dansSalle(salleId)) return false;
      return switch (onglet) {
        OngletContest.permanent => c.permanent,
        OngletContest.evenement => !c.permanent && !c.termine(jour),
        OngletContest.resultats => c.termine(jour),
      };
    }).toList();
    // résultats : du plus récent au plus ancien
    if (onglet == OngletContest.resultats) {
      liste.sort((a, b) => b.dateFin!.compareTo(a.dateFin!));
    }
    return liste;
  }

  void changerOnglet(OngletContest o) {
    onglet = o;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _desabonner();
    super.dispose();
  }
}

// Page Alti Ligue
class ClassementViewModel extends ChangeNotifier {
  final ContestRepository _repo;
  ClassementViewModel(this._repo);

  bool chargement = true;
  String? erreur;
  TypeLigne type = TypeLigne.voie;
  List<Classement> classement = [];
  Map<int, String> nomsSalles = {};
  bool _disposed = false;

  Future<void> charger() async {
    final demande = type;
    try {
      final salles = await _repo.salles();
      final resultat = await _repo.classement(demande);
      if (_disposed || demande != type) return; // onglet changé entre-temps
      nomsSalles = {for (final s in salles) s.id: s.nom};
      classement = resultat;
      erreur = null;
    } catch (e) {
      erreur = e.toString();
    }
    if (_disposed) return;
    chargement = false;
    notifyListeners();
  }

  void changerType(TypeLigne t) {
    type = t;
    chargement = true;
    notifyListeners();
    charger();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
