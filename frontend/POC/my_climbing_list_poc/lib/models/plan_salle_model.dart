import 'dart:ui';

import 'package:my_climbing_list_poc/models/ligne_model.dart';

/**
 * Zone cliquable d'un plan de salle : relais de voie ("R7") ou secteur de
 * bloc. Les coordonnées sont exprimées dans le repère du viewBox SVG.
 */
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

  static String idPour(TypeLigne type, int numero) => '${prefixe(type)}$numero';

  static String prefixe(TypeLigne type) => switch (type) {
        TypeLigne.voie => 'R',
        TypeLigne.bloc => 'S',
      };

  static final _formatId = RegExp(r'^([RS])(\d+)$');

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

class PlanSalle {
  final String svgFond;

  final Rect viewBox;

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
