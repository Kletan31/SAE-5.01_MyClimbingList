import 'package:flutter/foundation.dart';
import 'package:my_climbing_list_poc/models/cotation.dart';
import 'package:my_climbing_list_poc/models/grimpe_model.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/seance_model.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';

class HomeViewModel extends ChangeNotifier {
  final ApiService _api;
  late final void Function() _desabonner;
  bool _disposed = false;

  HomeViewModel(this._api, ApiEvents events) {
    // Ce que l'accueil affiche : séances, grimpes, lignes et noms de salles
    _desabonner = events.ecouter(
      {Ressource.seance, Ressource.grimpe, Ressource.lignes, Ressource.salles},
      () => charger(silencieux: true),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _desabonner();
    super.dispose();
  }

  List<Session> sessions = [];
  bool chargement = true;
  String? erreur;

  Future<void> charger({bool silencieux = false}) async {
    if (!silencieux) {
      chargement = true;
      erreur = null;
      notifyListeners();
    }
    try {
      final nomsSalles = {for (final s in await _api.getSalles()) s.id: s.nom};
      final lignes = {for (final l in await _api.getLignes()) l.id: l};
      final seances = await _api.getSeances(userId: idUtilisateurCourant);

      // Grimpes regroupées par séance
      final grimpesParSeance = <int, List<Grimpe>>{};
      for (final g in await _api.getGrimpes()) {
        grimpesParSeance.putIfAbsent(g.idSeance, () => []).add(g);
      }

      sessions = [
        for (final s in seances)
          _construireSession(
              s, grimpesParSeance[s.idSeance] ?? const [], lignes, nomsSalles),
      ]..sort((a, b) => b.date.compareTo(a.date));
      erreur = null;
    } catch (e) {
      erreur = e.toString();
    }
    if (_disposed) return;
    chargement = false;
    notifyListeners();
  }

  Session _construireSession(
    Seance seance,
    List<Grimpe> grimpes,
    Map<int, Ligne> lignes,
    Map<int, String> nomsSalles,
  ) {
    final items = [
      for (final g in grimpes)
        if (lignes[g.idLigne] case final ligne?)
          LigneGrimpee(ligne: ligne, grimpe: g),
    ];
    // Une séance peut toucher plusieurs salles (via ses lignes)
    final noms = {
      for (final i in items)
        nomsSalles[i.ligne.salleId] ?? 'Salle ${i.ligne.salleId}'
    };
    return Session(
      id: seance.idSeance,
      date: seance.date,
      nom: noms.isEmpty ? 'Séance' : noms.join(', '),
      items: items,
    );
  }

  // Aperçu de la semaine (depuis lundi)
  List<Session> get sessionsSemaine {
    final now = DateTime.now();
    final lundi = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    return sessions.where((s) => !s.date.isBefore(lundi)).toList();
  }

  int get nbSessionsSemaine => sessionsSemaine.length;
  int get monteesSemaine => sessionsSemaine.fold(0, (t, s) => t + s.montees);
  int get topsSemaine => sessionsSemaine.fold(0, (t, s) => t + s.tops);
  String? get maxSemaine =>
      cotationMax(sessionsSemaine.map((s) => s.max).whereType<String>());
}

/// Une ligne grimpée pendant une séance.
class LigneGrimpee {
  final Ligne ligne;
  final Grimpe grimpe;
  LigneGrimpee({required this.ligne, required this.grimpe});
}

/// Séance construite à partir de [Seance], [Grimpe] et [Ligne] de l'API.
class Session {
  final int id;
  final DateTime date;
  final String nom;
  final List<LigneGrimpee> items;
  Session(
      {required this.id,
      required this.date,
      required this.nom,
      required this.items});

  bool get _toutBloc =>
      items.every((i) => i.ligne.type.toLowerCase().contains('bloc'));
  bool get _toutVoie =>
      items.every((i) => !i.ligne.type.toLowerCase().contains('bloc'));
  String get typeLabel => items.isEmpty
      ? '-'
      : (_toutBloc ? 'Boulder' : (_toutVoie ? 'Route' : 'Mixte'));

  /// Montée = nombre total de montées
  int get montees => items.fold(0, (t, i) => t + i.grimpe.montee);

  /// Top = nombre de lignes réussies
  int get tops => items.fold(0, (t, i) => t + i.grimpe.top);

  /// Max = cotation la plus haute parmi les lignes réussies
  String? get max => cotationMax(
      items.where((i) => i.grimpe.top > 0).map((i) => i.ligne.cotation));
}
