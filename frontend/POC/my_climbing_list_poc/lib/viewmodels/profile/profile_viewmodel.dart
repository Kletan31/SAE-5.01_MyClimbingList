import 'package:flutter/foundation.dart';
import 'package:my_climbing_list_poc/models/cotation.dart';
import 'package:my_climbing_list_poc/models/ligne_carnet_model.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/user_model.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';

// Nombre de tops et de flashs sur un ensemble de lignes grimpées.
class StatsGrimpe {
  final int top, flash;
  const StatsGrimpe({this.top = 0, this.flash = 0});
}

class AccountViewModel extends ChangeNotifier {
  final ApiService _api;
  late final void Function() _desabonner;
  bool _disposed = false;

  AccountViewModel(this._api, ApiEvents events) {
    _desabonner = events.ecouter(
      {
        Ressource.seance,
        Ressource.grimpe,
        Ressource.lignes,
        Ressource.salles,
        Ressource.users,
      },
      () => charger(silencieux: true),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _desabonner();
    super.dispose();
  }

  // état de l'écran
  bool chargement = true;
  String? erreur;
  User? user;
  TypeLigne type = TypeLigne.voie;
  int nbSeances = 0;

  List<LigneCarnet> _carnet = [];
  Map<int, String> _nomsSalles = {};

  // Actions
  Future<void> charger({bool silencieux = false}) async {
    if (!silencieux) {
      chargement = true;
      erreur = null;
      notifyListeners();
    }
    try {
      user = await _api.getProfil();
      final salles = await _api.getSalles();
      _nomsSalles = {for (final s in salles) s.id: s.nom};
      nbSeances = (await _api.getSeances(avecGrimpes: false)).length;
      _carnet = await _api.getCarnet();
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
    notifyListeners();
  }

  // Données affichées
  String get nomUtilisateur => user?.nomUtilisateur ?? '-';

  List<LigneCarnet> get _carnetType =>
      _carnet.where((c) => c.ligne.typeLigne == type).toList();

  StatsGrimpe get moulinette => StatsGrimpe(
        top: _carnetType.fold(0, (total, c) => total + c.tops),
        flash: _carnetType.where((c) => c.flash).length,
      );

  // Un bloc ne se grimpe pas en tête : ses tops sont dans les champs communs,
  // et l'écran n'affiche que `tete` en mode Bloc.
  StatsGrimpe get tete {
    if (type == TypeLigne.bloc) return moulinette;
    return StatsGrimpe(
      top: _carnetType.fold(0, (total, c) => total + c.topsTete),
      flash: _carnetType.where((c) => c.flashTete).length,
    );
  }

  // Salle où l'utilisateur a grimpé le plus de lignes de ce type
  String? get salleFavorite {
    final nb = <int, int>{};
    for (final c in _carnetType) {
      nb[c.ligne.salleId] = (nb[c.ligne.salleId] ?? 0) + 1;
    }
    if (nb.isEmpty) return null;
    final id = nb.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    return _nomsSalles[id] ?? 'Salle $id';
  }

  String? get profilFavori =>
      _favori(_carnetType.map((c) => c.ligne.style).nonNulls);
  String? get styleFavori =>
      _favori(_carnetType.map((c) => c.ligne.propriete.nom));

  // Cotation la plus haute parmi les lignes réussies, hors cotations masquées
  String? get cotationMaxi => cotationMax(_carnetType
      .where((c) => c.reussie)
      .map((c) => c.ligne.cotation)
      .nonNulls);

  String? _favori(Iterable<String> valeurs) {
    final nb = <String, int>{};
    for (final valeur in valeurs) {
      nb[valeur] = (nb[valeur] ?? 0) + 1;
    }
    if (nb.isEmpty) return null;
    return nb.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }
}
