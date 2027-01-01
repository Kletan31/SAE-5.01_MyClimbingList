import 'package:flutter/foundation.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/progression_model.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';

class SalleViewModel extends ChangeNotifier {
  final ApiService _api;
  late final List<void Function()> _desabonnements;
  bool _disposed = false;

  SalleViewModel(this._api, ApiEvents events) {
    _desabonnements = [
      // Une nouvelle séance change la progression
      events.ecouter(
        {Ressource.seance, Ressource.grimpe, Ressource.lignes},
        chargerProgressions,
      ),
      // Le favori peut aussi changer depuis le détail d'une salle
      events.ecouter({Ressource.favoris}, chargerFavori),
    ];
  }

  @override
  void dispose() {
    _disposed = true;
    for (final desabonner in _desabonnements) {
      desabonner();
    }
    super.dispose();
  }

  List<Salle> salles = [];
  bool chargement = true;
  String? erreur;
  Map<int, ProgressionSalle>? _progressions;
  int? salleFavoriteId;

  bool estFavori(int salleId) => salleFavoriteId == salleId;

  /// null tant que la progression n'est pas disponible (chargement ou erreur).
  Progression? progression(int salleId, TypeLigne type) {
    final progressions = _progressions;
    if (progressions == null) return null;
    return progressions[salleId]?.de(type) ?? Progression.aucune;
  }

  Future<void> charger() async {
    chargement = true;
    erreur = null;
    notifyListeners();
    final progressions = chargerProgressions();
    try {
      await Future.wait([
        _chargerSalles(),
        chargerFavori(),
      ]);
    } catch (e) {
      erreur = e.toString();
    }
    chargement = false;
    notifyListeners();
    await progressions;
  }

  // L'API trie par nom
  Future<void> _chargerSalles() async {
    salles = await _api.getSalles();
    salles.sort((a, b) => a.id.compareTo(b.id));
  }

  /// Une erreur ici n'empêche pas d'afficher les salles.
  Future<void> chargerProgressions() async {
    try {
      final progressions = await _api.getProgressions();
      _progressions = {for (final p in progressions) p.salleId: p};
    } catch (e) {
      _progressions = null;
      debugPrint('Progressions indisponibles : $e');
    }
    if (!_disposed) notifyListeners();
  }

  /// Une erreur ici n'empêche pas d'afficher les salles.
  Future<void> chargerFavori() async {
    try {
      final profil = await _api.getProfil();
      salleFavoriteId = profil.salleFavoriteId;
    } catch (e) {
      debugPrint('Salle favorite indisponible : $e');
    }
    if (!_disposed) notifyListeners();
  }

  /// Met la salle en favori, ou la retire si elle l'était déjà.
  /// L'étoile change tout de suite et revient en arrière si l'API échoue.
  Future<void> basculerFavori(int salleId) async {
    final ancien = salleFavoriteId;
    salleFavoriteId = ancien == salleId ? null : salleId;
    notifyListeners();
    try {
      if (ancien == salleId) {
        await _api.removeFavori(salleId);
      } else {
        await _api.setFavori(salleId);
      }
    } catch (e) {
      salleFavoriteId = ancien;
      if (!_disposed) notifyListeners();
      rethrow;
    }
  }
}
