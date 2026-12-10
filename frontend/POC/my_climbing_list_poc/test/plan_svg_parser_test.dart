import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/plan_salle_model.dart';
import 'package:my_climbing_list_poc/models/propriete_model.dart';
import 'package:my_climbing_list_poc/services/plan_svg_parser.dart';

String _svg(String contenu, {String viewBox = '0 0 2000 2000'}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$viewBox">$contenu</svg>';

String _zone(String id, double x, double y) =>
    '<g id="$id"><circle class="primaryColor" cx="$x" cy="$y" r="10"/></g>';

Ligne _ligne({required String type, int? relais}) => Ligne(
      id: 1,
      salleId: 1,
      relais: relais,
      proprieteId: 1,
      propriete: const Propriete(id: 1, nom: 'resi', couleurHex: '#f00'),
      type: type,
      style: 'dalle',
      cotation: '6a',
      couleur: 'Bleu',
      secteur: null,
      dateCreation: DateTime(2026),
    );

void main() {
  group('Convention de jointure R/S', () {
    test('idPour applique le préfixe de la discipline', () {
      expect(ZonePlan.idPour(TypeLigne.voie, 7), 'R7');
      expect(ZonePlan.idPour(TypeLigne.bloc, 7), 'S7');
    });

    test('analyserId refuse les ids hors convention', () {
      expect(ZonePlan.analyserId('R12'), (type: TypeLigne.voie, numero: 12));
      expect(ZonePlan.analyserId('S3'), (type: TypeLigne.bloc, numero: 3));
      for (final id in ['', 'R', 'X7', 'r7', 'R7a', 'voie']) {
        expect(ZonePlan.analyserId(id), isNull, reason: id);
      }
    });

    test('Ligne.zoneId dépend du type et du relais', () {
      expect(_ligne(type: 'voie', relais: 7).zoneId, 'R7');
      expect(_ligne(type: 'bloc', relais: 7).zoneId, 'S7');
      expect(_ligne(type: 'voie').zoneId, isNull);
      expect(_ligne(type: 'inconnu', relais: 7).zoneId, isNull);
    });
  });

  group('PlanSvgParser sur un plan minimal', () {
    final plan = PlanSvgParser.parser(_svg('''
      <g id="fond"><polygon class="blackStroke largeStroke fillNone" points="100 100 900 100 900 700"/></g>
      <g id="etage" class="d-none"><rect x="0" y="0" width="10" height="10"/></g>
      <g id="voie">${_zone('R1', 200, 200)}${_zone('R2', 300, 200)}</g>
      <g id="bloc">${_zone('S1', 500, 500)}</g>
    '''));

    test('extrait les zones avec leur discipline et leurs coordonnées', () {
      expect(plan.viewBox, const Rect.fromLTWH(0, 0, 2000, 2000));
      expect(plan.zonesDe(TypeLigne.voie).map((z) => z.id), ['R1', 'R2']);
      expect(plan.zonesDe(TypeLigne.bloc).map((z) => z.id), ['S1']);
      final s1 = plan.zone('S1')!;
      expect(s1.centre, const Offset(500, 500));
      expect(s1.rayon, 10);
      expect(s1.numero, 1);
    });

    test('le fond ne contient plus ni zones, ni éléments masqués, ni classes',
        () {
      expect(plan.svgFond, isNot(contains('id="R1"')));
      expect(plan.svgFond, isNot(contains('id="S1"')));
      expect(plan.svgFond, isNot(contains('etage')));
      expect(plan.svgFond, isNot(contains('class=')));
      expect(plan.svgFond, contains('stroke="#000000"'));
      expect(plan.svgFond, contains('stroke-width="6"'));
    });

    test('le cadrage englobe le dessin avec une marge', () {
      const marge = PlanSvgParser.margeCadrage;
      expect(
          plan.cadrage,
          const Rect.fromLTRB(
              100 - marge, 100 - marge, 900 + marge, 700 + marge));
    });

    test("l'ordre de la feuille de style l'emporte (fillNone après bgWhite)",
        () {
      final p = PlanSvgParser.parser(_svg(
          '<rect class="fillNone bgWhite" x="1" y="1" width="2" height="2"/>'));
      expect(p.svgFond, contains('fill="none"'));
      expect(p.svgFond, isNot(contains('#ffffff')));
    });

    test('une zone imbriquée dans une autre est ignorée (anomalie plan 18)',
        () {
      final p = PlanSvgParser.parser(_svg(
          '<g id="bloc"><g id="S10">${_zone('S91', 40, 40)}<path d="M0 0"/></g></g>'));
      expect(p.zones.map((z) => z.id), ['S10']);
      expect(p.zone('S10')!.centre, const Offset(40, 40));
    });

    test('un groupe R hors de #voie / #bloc est ignoré', () {
      final p = PlanSvgParser.parser(_svg(_zone('R1', 10, 10)));
      expect(p.zones, isEmpty);
      expect(p.cadrage.contains(const Offset(10, 10)), isTrue);
    });
  });

  group('PlanSvgParser : données invalides', () {
    void invalide(String svg) => expect(
        () => PlanSvgParser.parser(svg), throwsA(isA<FormatException>()));

    test('XML illisible', () => invalide('<svg><g></svg>'));
    test('racine non svg', () => invalide('<html viewBox="0 0 1 1"/>'));
    test('viewBox absent', () => invalide('<svg/>'));
    test('viewBox incomplet', () => invalide(_svg('', viewBox: '0 0 2000')));
    test('relais dans le groupe bloc',
        () => invalide(_svg('<g id="bloc">${_zone('R1', 1, 1)}</g>')));
    test('secteur dans le groupe voie',
        () => invalide(_svg('<g id="voie">${_zone('S1', 1, 1)}</g>')));
    test('zone en double', () {
      invalide(
          _svg('<g id="voie">${_zone('R1', 1, 1)}${_zone('R1', 2, 2)}</g>'));
    });
    test(
        'zone sans cercle',
        () =>
            invalide(_svg('<g id="voie"><g id="R1"><path d="M0 0"/></g></g>')));
    test('zone hors du viewBox',
        () => invalide(_svg('<g id="voie">${_zone('R1', 2500, 10)}</g>')));
  });

  group('Plans réels (docs/map_data)', () {
    final manifeste =
        jsonDecode(File('docs/map_data/map_manifest.json').readAsStringSync())
            as Map<String, dynamic>;
    final coordonnees = (jsonDecode(
            File('docs/map_data/zone_coordinates.json').readAsStringSync())
        as Map<String, dynamic>)['maps'] as Map<String, dynamic>;

    // Zones imbriquées dans une autre zone : seule la zone englobante est gardée
    const imbriquees = {
      18: {'S91', 'S92'}
    };

    for (final carte
        in (manifeste['maps'] as List).cast<Map<String, dynamic>>()) {
      final id = carte['mapId'];
      test('plan $id (${carte['svgId']})', () {
        // les assets de l'application sont des copies exactes de la doc
        final asset = File('assets/plans/$id.svg').readAsStringSync();
        expect(asset, File('docs/map_data/maps/$id.svg').readAsStringSync());

        final plan = PlanSvgParser.parser(asset);
        final ignorees = imbriquees[id] ?? const <String>{};
        expect(
            plan.zonesDe(TypeLigne.voie), hasLength(carte['routeZoneCount']));
        expect(plan.zonesDe(TypeLigne.bloc),
            hasLength(carte['blocZoneCount'] - ignorees.length));

        for (final ref
            in (coordonnees['$id'] as List).cast<Map<String, dynamic>>()) {
          if (ignorees.contains(ref['id'])) {
            expect(plan.zone(ref['id'] as String), isNull);
            continue;
          }
          final zone = plan.zone(ref['id'] as String)!;
          expect(zone.centre.dx, closeTo(ref['x'] as num, 1e-6));
          expect(zone.centre.dy, closeTo(ref['y'] as num, 1e-6));
        }
        expect(plan.svgFond, isNot(contains('class=')));
        expect(plan.viewBox.contains(plan.cadrage.topLeft), isTrue);
        expect(plan.cadrage.width, greaterThan(plan.viewBox.width / 4));
      });
    }
  });
}
