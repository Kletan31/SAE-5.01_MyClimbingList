import 'dart:ui';

import 'package:my_climbing_list_poc/models/ligne_model.dart';

/// Zone cliquable d'un plan de salle : relais de voie ("R7") ou secteur de
/// bloc ("S7"). Les coordonnées sont exprimées dans le repère du viewBox SVG.
class ZonePlan {
  final String id;
  final TypeLigne type;
  final int numero;
  final Offset centre;
  final double rayon;

  const ZonePlan({
    required this.id,
    required this.type,
    required this.numero,
    required this.centre,
    required this.rayon,
  });

  /// Convention de jointure historique entre une ouverture et le plan :
  /// voie + relais 7 => "R7", bloc + relais 7 => "S7".
  static String idPour(TypeLigne type, int numero) => '${prefixe(type)}$numero';

  static String prefixe(TypeLigne type) => switch (type) {
        TypeLigne.voie => 'R',
        TypeLigne.bloc => 'S',
      };

  static final _formatId = RegExp(r'^([RS])(\d+)$');

  /// Décompose "R7" en (voie, 7). Renvoie null si l'id ne suit pas la convention.
  static ({TypeLigne type, int numero})? analyserId(String id) {
    final m = _formatId.firstMatch(id);
    if (m == null) return null;
    return (
      type: m.group(1) == 'R' ? TypeLigne.voie : TypeLigne.bloc,
      numero: int.parse(m.group(2)!),
    );
  }

  String get libelle => switch (type) {
        TypeLigne.voie => 'Relais $numero',
        TypeLigne.bloc => 'Secteur $numero',
      };

  @override
  String toString() => 'ZonePlan($id, $centre)';
}

/// Plan 2D d'une salle, prêt à l'affichage.
class PlanSalle {
  /// SVG du fond de plan, normalisé pour flutter_svg (styles CSS remplacés par
  /// des attributs) et débarrassé des zones, qui sont dessinées par Flutter.
  final String svgFond;

  /// Repère logique du plan (viewBox SVG) : fond et zones le partagent.
  final Rect viewBox;

  /// Emprise utile du dessin (dans le viewBox), pour le cadrage initial.
  final Rect cadrage;

  final List<ZonePlan> zones;

  const PlanSalle({
    required this.svgFond,
    required this.viewBox,
    required this.cadrage,
    required this.zones,
  });

  List<ZonePlan> zonesDe(TypeLigne type) =>
      zones.where((z) => z.type == type).toList();

  ZonePlan? zone(String id) {
    for (final z in zones) {
      if (z.id == id) return z;
    }
    return null;
  }
}
