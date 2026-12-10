import 'package:flutter/foundation.dart';
import 'package:my_climbing_list_poc/models/grimpe_model.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';

class CarnetItem {
  final Ligne ligne;
  final Grimpe grimpe;
  final DateTime date;
  final String salle;

  const CarnetItem({
    required this.ligne,
    required this.grimpe,
    required this.date,
    required this.salle,
  });
}

class CarnetViewModel extends ChangeNotifier {
  final ApiService _api;
  late final void Function() _desabonner;
  bool _disposed = false;

  CarnetViewModel(this._api, ApiEvents events) {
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

  bool chargement = true;
  String? erreur;
  bool flashActif = false;
  bool topActif = false;
  List<CarnetItem> _items = [];

  Future<void> charger({bool silencieux = false}) async {
    if (!silencieux) {
      chargement = true;
      erreur = null;
      notifyListeners();
    }
    try {
      final lignes = {
        for (final ligne in await _api.getLignes()) ligne.id: ligne
      };
      final salles = {
        for (final salle in await _api.getSalles()) salle.id: salle.nom
      };
      final dates = {
        for (final seance
            in await _api.getSeances(userId: idUtilisateurCourant))
          seance.idSeance: seance.date
      };
      _items = [
        for (final grimpe in await _api.getGrimpes())
          if ((dates[grimpe.idSeance], lignes[grimpe.idLigne])
              case (final date?, final ligne?))
            CarnetItem(
              ligne: ligne,
              grimpe: grimpe,
              date: date,
              salle: salles[ligne.salleId] ?? 'Salle ${ligne.salleId}',
            ),
      ]..sort((a, b) => b.date.compareTo(a.date));
      erreur = null;
    } catch (e) {
      erreur = e.toString();
    }
    if (_disposed) return;
    chargement = false;
    notifyListeners();
  }

  void changerFlash() {
    flashActif = !flashActif;
    notifyListeners();
  }

  void changerTop() {
    topActif = !topActif;
    notifyListeners();
  }

  List<CarnetItem> get items => _items.where((item) {
        return (!flashActif || item.grimpe.flash) &&
            (!topActif || item.grimpe.top > 0);
      }).toList();
}
