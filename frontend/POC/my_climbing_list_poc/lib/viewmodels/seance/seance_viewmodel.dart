import 'package:flutter/foundation.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/progression_model.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';

// POC : pas d'authentification, on prend l'utilisateur 1
const int _userId = 1;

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
        _api.getSalles().then((s) => salles = s),
        chargerFavori(),
      ]);
    } catch (e) {
      erreur = e.toString();
    }
    chargement = false;
    notifyListeners();
    await progressions;
  }

  /// Une erreur ici n'empêche pas d'afficher les salles.
  Future<void> chargerProgressions() async {
    try {
      final progressions = await _api.getProgressions(userId: _userId);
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
      salleFavoriteId = await _api.getFavori(userId: _userId);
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
      await _api.setFavori(userId: _userId, salleId: salleFavoriteId);
    } catch (e) {
      salleFavoriteId = ancien;
      if (!_disposed) notifyListeners();
      rethrow;
    }
  }

  Future<void> ajouter(Salle s) async {
    final creee = await _api.createSalle(s);
    salles = [...salles, creee]; // opérateur spread : copie de la liste + ajout de l'élément
    notifyListeners();
  }

  Future<void> modifier(Salle s) async {
    final maj = await _api.updateSalle(s);
    salles = salles
    .map((salle) => salle.id == maj.id ? maj : salle)
    .toList();
    notifyListeners();
  }

  Future<void> supprimer(int id) async {
    await _api.deleteSalle(id);
    salles = salles.where((s) => s.id != id).toList();
    notifyListeners();
  }

  void afficherStats(int salleId) {
    print("Affichage stats $salleId");
  }
}
