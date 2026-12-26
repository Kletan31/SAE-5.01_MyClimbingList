import 'package:flutter/foundation.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/models/suivi_model.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';

/// Choix des salles autorisées à consulter les séances de l'utilisateur
/// (suivi d'entraînement). La sélection n'est envoyée qu'à l'enregistrement.
class SuiviViewModel extends ChangeNotifier {
  final ApiService _api;
  bool _disposed = false;

  SuiviViewModel(this._api);

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  // état de l'écran
  bool chargement = true;
  bool enregistrement = false;
  String? erreur;
  List<Salle> salles = [];

  // salles autorisées côté serveur / sélection en cours à l'écran
  Set<int> _autorisees = {};
  Set<int> _selection = {};

  bool estSelectionnee(int salleId) => _selection.contains(salleId);

  Future<void> charger() async {
    chargement = true;
    erreur = null;
    notifyListeners();
    try {
      salles = await _api.getSalles();
      _autorisees = {
        for (final s in await _api.getSuivis(idUtilisateurCourant))
          if (s.idSalle != null) s.idSalle!,
      };
      _selection = {..._autorisees};
    } catch (e) {
      erreur = e.toString();
    }
    if (_disposed) return;
    chargement = false;
    notifyListeners();
  }

  void basculer(int salleId) {
    if (!_selection.remove(salleId)) _selection.add(salleId);
    notifyListeners();
  }

  /// Enregistre la sélection : ajoute les nouvelles salles, retire les
  /// salles décochées. Lève une exception si l'enregistrement échoue.
  Future<void> enregistrer() async {
    enregistrement = true;
    notifyListeners();
    try {
      for (final id in _selection.difference(_autorisees)) {
        await _api
            .addSuivi(Suivi(idUtilisateur: idUtilisateurCourant, idSalle: id));
      }
      for (final id in _autorisees.difference(_selection)) {
        await _api.removeSuivi(
            Suivi(idUtilisateur: idUtilisateurCourant, idSalle: id));
      }
      _autorisees = {..._selection};
    } finally {
      if (!_disposed) {
        enregistrement = false;
        notifyListeners();
      }
    }
  }
}
