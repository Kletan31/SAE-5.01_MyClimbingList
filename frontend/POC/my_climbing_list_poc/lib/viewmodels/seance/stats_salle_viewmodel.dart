import 'package:flutter/foundation.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/propriete_model.dart';
import 'package:my_climbing_list_poc/models/stats_salle_model.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';

/// Statistiques des ouvertures d'une salle.
///
/// Plusieurs styles et propriétés peuvent être cochés : une ouverture est
/// retenue si son style et sa propriété le sont. Une rangée sans aucun filtre
/// coché ne filtre rien. Les filtres agissent sur le graphe et les compteurs ;
/// les répartitions portent toujours sur toutes les ouvertures du type affiché.
class StatsSalleViewModel extends ChangeNotifier {
  StatsSalleViewModel(this._api, this.salleId);

  static final List<String> _cotations = [
    for (var niveau = 4; niveau <= 9; niveau++)
      for (final lettre in ['a', 'b', 'c']) '$niveau$lettre',
  ];

  static const _ordreStyles = [
    'dalle',
    'dièdre',
    'vertical',
    'dévers',
    'toit',
    'réta',
    'volume',
  ];

  final ApiService _api;
  final int salleId;
  bool _disposed = false;

  bool chargement = true;
  String? erreur;
  TypeLigne type = TypeLigne.voie;
  final Set<String> stylesActifs = {};
  final Set<String> proprietesActives = {};
  List<Ligne> _lignes = [];

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> charger() async {
    try {
      _lignes = await _api.getLignes(salleId: salleId);
    } catch (e) {
      erreur = e.toString();
    }
    chargement = false;
    if (!_disposed) notifyListeners();
  }

  List<Ligne> get _lignesDuType =>
      _lignes.where((l) => l.typeLigne == type).toList();

  List<Ligne> get _lignesFiltrees => _lignesDuType
      .where((l) => stylesActifs.isEmpty || stylesActifs.contains(l.style))
      .where((l) =>
          proprietesActives.isEmpty ||
          proprietesActives.contains(l.propriete.nom))
      .toList();

  int get total => _lignesFiltrees.length;
  int get enTete => _lignesFiltrees.where((l) => l.enTete).length;
  int get moulinette => total - enTete;

  List<StatCotation> get cotations {
    final lignes = _lignesFiltrees;
    return _cotations.map((cotation) {
      final concernees = lignes
          .where((l) => (l.cotation ?? '').toLowerCase().startsWith(cotation))
          .toList();
      return StatCotation(
        cotation: type == TypeLigne.bloc ? cotation.toUpperCase() : cotation,
        total: concernees.length,
        enTete: concernees.where((l) => l.enTete).length,
      );
    }).toList();
  }

  List<Repartition> get styles {
    final lignes = _lignesDuType;
    final presents = lignes.map((l) => l.style).nonNulls.toSet();
    return [
      ..._ordreStyles.where(presents.contains),
      ...presents.where((s) => !_ordreStyles.contains(s)),
    ]
        .map((style) => Repartition(
              nom: style,
              nombre: lignes.where((l) => l.style == style).length,
              total: lignes.length,
            ))
        .toList();
  }

  List<Repartition> get proprietes {
    final lignes = _lignesDuType;
    final presentes = <int, Propriete>{
      for (final l in lignes) l.propriete.id: l.propriete,
    };
    return presentes.values
        .map((p) => Repartition(
              nom: p.nom,
              nombre: lignes.where((l) => l.propriete.id == p.id).length,
              total: lignes.length,
              couleurHex: p.couleurHex,
            ))
        .toList()
      ..sort((a, b) => b.nombre.compareTo(a.nombre));
  }

  void changerType(TypeLigne nouveau) {
    type = nouveau;
    stylesActifs.clear();
    proprietesActives.clear();
    notifyListeners();
  }

  void basculerStyle(String style) {
    if (!stylesActifs.remove(style)) stylesActifs.add(style);
    notifyListeners();
  }

  void basculerPropriete(String propriete) {
    if (!proprietesActives.remove(propriete)) proprietesActives.add(propriete);
    notifyListeners();
  }
}
