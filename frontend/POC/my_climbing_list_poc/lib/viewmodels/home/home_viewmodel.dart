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
      // Une ancienne séance peut contenir des lignes démontées depuis
      final toutesLignes = await _api.getLignes(statut: StatutLigne.toutes);
      final lignes = {for (final l in toutesLignes) l.id: l};
      final seances = await _api.getSeances();

      sessions = [
        for (final s in seances) _construireSession(s, lignes, nomsSalles),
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
    Map<int, Ligne> lignes,
    Map<int, String> nomsSalles,
  ) {
    final items = [
      for (final g in seance.grimpes ?? const <Grimpe>[])
        if (lignes[g.idLigne] case final ligne?)
          LigneGrimpee(ligne: ligne, grimpe: g),
    ];
    return Session(
      id: seance.idSeance,
      date: seance.date,
      nom: nomsSalles[seance.salleId] ?? 'Salle ${seance.salleId}',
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

  /// Montée = nombre total de montées, en moulinette et en tête
  int get montees =>
      items.fold(0, (t, i) => t + i.grimpe.montee + i.grimpe.monteeTete);

  /// Top = nombre total de tops, en moulinette et en tête
  int get tops => items.fold(0, (t, i) => t + i.grimpe.top + i.grimpe.topTete);

  /// Max = cotation la plus haute parmi les lignes réussies, hors cotations
  /// masquées
  String? get max => cotationMax(items
      .where((i) => i.grimpe.top > 0 || i.grimpe.topTete > 0)
      .map((i) => i.ligne.cotation)
      .nonNulls);
}
