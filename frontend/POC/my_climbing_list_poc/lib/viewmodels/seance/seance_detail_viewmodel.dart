import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/models/grimpe_model.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/plan_salle_model.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';
import 'package:my_climbing_list_poc/widgets/ligne_table.dart';

class SeanceDetailViewModel extends ChangeNotifier {
  final ApiService _api;
  final int salleId;
  SeanceDetailViewModel(this._api, this.salleId);

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  bool chargement = true;
  String? erreur;
  Salle? salle;
  TypeLigne type = TypeLigne.voie;
  bool vueCarte = true;
  bool favori = false;

  PlanSalle? plan;
  String? erreurPlan;
  final Map<TypeLigne, String> _zoneActive = {};
  final Map<TypeLigne, List<ZonePlan>> _zonesVisibles = {};
  final Map<TypeLigne, List<Ligne>> _lignesHorsPlan = {};
  final Set<int> _selection = {}; // id des lignes sélectionnées

  bool estSelectionnee(int ligneId) => _selection.contains(ligneId);
  bool get aSelection => _selection.isNotEmpty; // pilote l'affichage du bouton
  int get nbSelection => _selection.length;

  List<Ligne> _lignes = [];
  final Set<int> _fait = {}; // ids des lignes cochées
  final Map<int, List<Grimpe>> _grimpesParLigne = {};

  List<Ligne> get lignesSelectionnees =>
      _lignes.where((l) => _selection.contains(l.id)).toList();

  List<Ligne> get lignesFiltrees =>
      _lignes.where((l) => l.type == type.name).toList();

  List<ZonePlan> get zonesVisibles => _zonesVisibles[type] ?? const [];

  List<Ligne> get lignesHorsPlan => _lignesHorsPlan[type] ?? const [];

  String? get zoneActive => _zoneActive[type];

  List<Ligne> get lignesDeLaZone {
    if (plan == null) return lignesFiltrees;
    final zone = zoneActive;
    if (zone == null) return const [];
    return lignesFiltrees.where((l) => l.zoneId == zone).toList();
  }

  bool estFaite(int ligneId) => _fait.contains(ligneId);

  void _indexerZones() {
    _zonesVisibles.clear();
    _lignesHorsPlan.clear();
    final p = plan;
    if (p == null) return;
    for (final t in TypeLigne.values) {
      final lignes = _lignes.where((l) => l.type == t.name);
      final idsPlan = p.zonesDe(t).map((z) => z.id).toSet();
      final idsUtilises = lignes.map((l) => l.zoneId).toSet();
      _zonesVisibles[t] = p
          .zonesDe(t)
          .where((z) => idsUtilises.contains(z.id))
          .toList()
        ..sort((a, b) => a.numero.compareTo(b.numero));
      _lignesHorsPlan[t] =
          lignes.where((l) => !idsPlan.contains(l.zoneId)).toList();
      if (_lignesHorsPlan[t]!.isNotEmpty) {
        debugPrint('Plan salle $salleId : ${_lignesHorsPlan[t]!.length} '
            '${t.name}(s) sans zone sur le plan '
            '(ids ${_lignesHorsPlan[t]!.map((l) => l.id).join(', ')})');
      }
    }
  }

  void _initZone(TypeLigne t) {
    final zones = _zonesVisibles[t] ?? const <ZonePlan>[];
    if (zones.any((z) => z.id == _zoneActive[t])) return;
    if (zones.isEmpty) {
      _zoneActive.remove(t);
    } else {
      _zoneActive[t] = zones.first.id;
    }
  }

  void choisirZone(String zoneId) {
    if (!zonesVisibles.any((z) => z.id == zoneId)) {
      debugPrint('choisirZone : $zoneId absente du plan pour ${type.name}');
      return;
    }
    if (_zoneActive[type] == zoneId) return;
    _zoneActive[type] = zoneId;
    notifyListeners();
  }

  Future<void> charger() async {
    try {
      salle = await _api.getSalle(salleId);
      favori = await _lireFavori();
      _lignes = await _api.getLignes(salleId: salleId);

      final grimpes = await _api.getGrimpes();
      _grimpesParLigne.clear();
      for (final grimpe in grimpes) {
        _grimpesParLigne.putIfAbsent(grimpe.idLigne, () => []).add(grimpe);
      }

      await _chargerPlan();
    } catch (e) {
      erreur = e.toString();
    }

    chargement = false;
    if (!_disposed) notifyListeners();
  }

  // Sans favori connu, la page reste utilisable
  Future<bool> _lireFavori() async {
    try {
      final profil = await _api.getProfil();
      return profil.salleFavoriteId == salleId;
    } catch (e) {
      debugPrint('Salle favorite indisponible : $e');
      return false;
    }
  }

  Future<void> _chargerPlan() async {
    try {
      plan = await _api.getPlanSalle(salleId);
      erreurPlan = null;
    } catch (e) {
      plan = null;
      erreurPlan = e.toString();
      debugPrint('Plan salle $salleId : $e');
    }
    _indexerZones();
    TypeLigne.values.forEach(_initZone);
  }

  void changerType(TypeLigne t) {
    type = t;
    _initZone(t);
    notifyListeners();
  }

  void basculerVue() {
    vueCarte = !vueCarte;
    notifyListeners();
  }

  /// Même comportement que l'étoile de la liste des salles.
  Future<void> basculerFavori() async {
    favori = !favori;
    notifyListeners();
    try {
      if (favori) {
        await _api.setFavori(salleId);
      } else {
        await _api.removeFavori(salleId);
      }
    } catch (e) {
      favori = !favori;
      if (!_disposed) notifyListeners();
      rethrow;
    }
  }

  Future<void> basculerFait(int ligneId) async {
    _fait.contains(ligneId) ? _fait.remove(ligneId) : _fait.add(ligneId);
    notifyListeners();
    // await _api.enregistrerSuivi(ligneId, _fait.contains(ligneId));
  }

  void basculerSelection(int ligneId) {
    if (!_selection.remove(ligneId)) _selection.add(ligneId);
    notifyListeners(); // redessine l'écran
  }

  void viderSelection() {
    _selection.clear();
    notifyListeners();
  }

  AffichageCase caseCochee(int ligneId) {
    final grimpes = _grimpesParLigne[ligneId] ?? [];

    if (grimpes.isEmpty) {
      return AffichageCase.vide;
    }

    final estTop = grimpes.any((g) => g.top > 0 || g.topTete > 0);

    if (estTop) {
      return AffichageCase.caseCochee;
    }

    return AffichageCase.caseNonCochee;
  }
}
