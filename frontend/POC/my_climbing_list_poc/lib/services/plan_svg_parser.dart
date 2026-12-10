import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/plan_salle_model.dart';
import 'package:xml/xml.dart';

/// Transforme le SVG brut d'un plan de salle (format de l'ancienne webapp,
/// fourni aujourd'hui en asset et demain par l'API) en [PlanSalle].
///
/// - extrait les zones `R<n>` (groupe `#voie`) et `S<n>` (groupe `#bloc`)
///   avec la position de leur cercle ;
/// - retire ces zones du fond : Flutter les dessine lui-même par-dessus ;
/// - remplace les classes CSS par des attributs SVG, car flutter_svg
///   n'applique pas de feuille de style externe.
///
/// Lève une [FormatException] si le SVG ne respecte pas la convention.
class PlanSvgParser {
  PlanSvgParser._();

  /// Styles des classes utilisées par les plans, dans l'ordre de
  /// docs/map_data/svg-style-reference.css : en cas de conflit, la dernière
  /// classe de cette liste l'emporte, comme en CSS.
  static const Map<String, Map<String, String>> stylesClasses = {
    'primaryColor': {'fill': '#e54617'},
    'bgGray': {'fill': '#cccccc'},
    'bgWhite': {'fill': '#ffffff'},
    'bgVert': {'fill': '#95c11f'},
    'largeStroke': {'stroke-width': '6'},
    'regularStroke': {'stroke-width': '3'},
    'blackStroke': {'stroke': '#000000'},
    'grayStroke': {'stroke': '#cccccc'},
    'dotGray': {'stroke-dasharray': '3 14'},
    'dotBlack': {'stroke-dasharray': '3 9'},
    'roundStroke': {'stroke-linecap': 'round', 'stroke-linejoin': 'round'},
    'fillNone': {'fill': 'none'},
  };

  /// Classe utilisée par la webapp pour masquer un élément (ex. `#etage` d'Albi).
  static const String classeMasquee = 'd-none';

  /// Marge ajoutée autour du dessin pour le cadrage initial.
  static const double margeCadrage = 40;

  static const Map<String, TypeLigne> _groupesDiscipline = {
    'voie': TypeLigne.voie,
    'bloc': TypeLigne.bloc,
  };

  static PlanSalle parser(String svg) {
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(svg);
    } on XmlException catch (e) {
      throw FormatException('Plan SVG illisible : ${e.message}');
    }
    final racine = doc.rootElement;
    if (racine.name.local != 'svg') {
      throw FormatException(
          'Plan SVG invalide : racine <${racine.name.local}> au lieu de <svg>');
    }
    final viewBox = _lireViewBox(racine);

    final zones = <ZonePlan>[];
    final groupesZones = <XmlElement>[];
    for (final groupe in racine.descendantElements) {
      if (groupe.name.local != 'g') continue;
      final id = groupe.getAttribute('id');
      final analyse = id == null ? null : ZonePlan.analyserId(id);
      if (analyse == null) continue;

      final discipline = _disciplineParente(groupe);
      if (discipline == null) continue; // groupe homonyme hors #voie / #bloc
      if (discipline != analyse.type) {
        throw FormatException(
            'Zone $id placée dans le groupe #${discipline.name} : '
            'les voies doivent commencer par R et les blocs par S');
      }
      if (zones.any((z) => z.id == id)) {
        throw FormatException('Zone $id présente plusieurs fois dans le plan');
      }
      // Anomalie connue (plan 18) : <g id="S10"><g id="S91"><circle/></g>…
      // Le groupe extérieur porte le numéro affiché : on garde celui-là.
      final englobante = groupe.ancestorElements
          .where(groupesZones.contains)
          .map((g) => g.getAttribute('id'))
          .firstOrNull;
      if (englobante != null) {
        debugPrint('PlanSvgParser : zone $id imbriquée dans $englobante, '
            'ignorée au profit de $englobante');
        continue;
      }

      final cercle = groupe.descendantElements
          .where((e) => e.name.local == 'circle')
          .firstOrNull;
      if (cercle == null) {
        throw FormatException('Zone $id sans cercle');
      }
      final centre = Offset(
        _lireNombre(cercle, 'cx', id!),
        _lireNombre(cercle, 'cy', id),
      );
      if (!viewBox.contains(centre)) {
        throw FormatException('Zone $id hors du viewBox ($centre)');
      }
      zones.add(ZonePlan(
        id: id,
        type: analyse.type,
        numero: analyse.numero,
        centre: centre,
        rayon: _lireNombre(cercle, 'r', id),
      ));
      groupesZones.add(groupe);
    }

    // Le fond ne garde ni les zones (dessinées par Flutter) ni les éléments masqués.
    for (final g in groupesZones) {
      g.remove();
    }
    racine.descendantElements
        .where((e) => _classes(e).contains(classeMasquee))
        .toList()
        .forEach((e) => e.remove());
    racine.descendantElements.forEach(_appliquerStyles);

    return PlanSalle(
      svgFond: doc.toXmlString(),
      viewBox: viewBox,
      cadrage: _calculerCadrage(racine, zones, viewBox),
      zones: List.unmodifiable(zones),
    );
  }

  static Rect _lireViewBox(XmlElement svg) {
    final brut = svg.getAttribute('viewBox');
    final valeurs =
        brut?.trim().split(RegExp(r'[\s,]+')).map(double.tryParse).toList();
    if (valeurs == null ||
        valeurs.length != 4 ||
        valeurs.any((v) => v == null) ||
        valeurs[2]! <= 0 ||
        valeurs[3]! <= 0) {
      throw FormatException('viewBox absent ou invalide : "$brut"');
    }
    return Rect.fromLTWH(valeurs[0]!, valeurs[1]!, valeurs[2]!, valeurs[3]!);
  }

  static TypeLigne? _disciplineParente(XmlElement e) {
    for (var p = e.parentElement; p != null; p = p.parentElement) {
      final d = _groupesDiscipline[p.getAttribute('id')];
      if (d != null) return d;
    }
    return null;
  }

  static double _lireNombre(XmlElement e, String attribut, String zoneId) {
    final v = double.tryParse(e.getAttribute(attribut) ?? '');
    if (v == null) {
      throw FormatException('Zone $zoneId : attribut "$attribut" invalide');
    }
    return v;
  }

  static Iterable<String> _classes(XmlElement e) =>
      (e.getAttribute('class') ?? '').split(' ').where((c) => c.isNotEmpty);

  static void _appliquerStyles(XmlElement e) {
    final classes = _classes(e).toSet();
    if (classes.isEmpty) return;
    for (final MapEntry(key: classe, value: styles) in stylesClasses.entries) {
      if (!classes.contains(classe)) continue;
      styles.forEach(e.setAttribute);
    }
    e.removeAttribute('class');
  }

  /// Emprise approximative du dessin, utilisée uniquement pour le cadrage
  /// initial (jamais pour positionner les zones). Les éléments transformés et
  /// les chemins `<path>` sont ignorés : les contours de salle sont des
  /// polygones/polylignes et suffisent à délimiter le dessin.
  static Rect _calculerCadrage(
      XmlElement svg, List<ZonePlan> zones, Rect viewBox) {
    final points = <Offset>[for (final z in zones) z.centre];
    double? nb(XmlElement e, String a) =>
        double.tryParse(e.getAttribute(a) ?? '');

    for (final e in svg.descendantElements) {
      if (e.getAttribute('transform') != null) continue;
      switch (e.name.local) {
        case 'line':
          final (x1, y1, x2, y2) =
              (nb(e, 'x1'), nb(e, 'y1'), nb(e, 'x2'), nb(e, 'y2'));
          if (x1 != null && y1 != null) points.add(Offset(x1, y1));
          if (x2 != null && y2 != null) points.add(Offset(x2, y2));
        case 'rect':
          final (x, y, w, h) =
              (nb(e, 'x'), nb(e, 'y'), nb(e, 'width'), nb(e, 'height'));
          if (x != null && y != null && w != null && h != null) {
            points
              ..add(Offset(x, y))
              ..add(Offset(x + w, y + h));
          }
        case 'circle':
          final (cx, cy) = (nb(e, 'cx'), nb(e, 'cy'));
          if (cx != null && cy != null) points.add(Offset(cx, cy));
        case 'polyline' || 'polygon':
          final v = (e.getAttribute('points') ?? '')
              .trim()
              .split(RegExp(r'[\s,]+'))
              .map(double.tryParse)
              .whereType<double>()
              .toList();
          for (var i = 0; i + 1 < v.length; i += 2) {
            points.add(Offset(v[i], v[i + 1]));
          }
      }
    }
    final dansViewBox = points.where(viewBox.contains).toList();
    if (dansViewBox.isEmpty) return viewBox;

    var gauche = dansViewBox.first.dx, droite = gauche;
    var haut = dansViewBox.first.dy, bas = haut;
    for (final p in dansViewBox) {
      gauche = min(gauche, p.dx);
      droite = max(droite, p.dx);
      haut = min(haut, p.dy);
      bas = max(bas, p.dy);
    }
    return Rect.fromLTRB(gauche, haut, droite, bas)
        .inflate(margeCadrage)
        .intersect(viewBox);
  }
}
