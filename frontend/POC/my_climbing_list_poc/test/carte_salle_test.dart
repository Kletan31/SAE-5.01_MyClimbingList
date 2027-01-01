@Skip('Tests obsolètes suite au retrait de mock_api_service')
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/plan_salle_model.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';
import 'package:my_climbing_list_poc/services/mock_api_service.dart';
import 'package:my_climbing_list_poc/services/plan_svg_parser.dart';
import 'package:my_climbing_list_poc/screens/seance/seance_detail_screen.dart';
import 'package:my_climbing_list_poc/viewmodels/seance/seance_detail_viewmodel.dart';
import 'package:my_climbing_list_poc/widgets/carte_salle.dart';
import 'package:my_climbing_list_poc/widgets/ligne_table.dart';
import 'package:provider/provider.dart';

final _plan = PlanSvgParser.parser('''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1000">
  <polygon class="blackStroke largeStroke fillNone" points="100 100 900 100 900 900 100 900"/>
  <g id="voie">
    <g id="R1"><circle cx="300" cy="300" r="10"/></g>
    <g id="R2"><circle cx="700" cy="700" r="10"/></g>
  </g>
  <g id="bloc"><g id="S1"><circle cx="500" cy="500" r="10"/></g></g>
</svg>''');

Finder _zone(String id) => find.byKey(ValueKey('zone-$id'));

class _ApiSansPlan extends MockApiService {
  _ApiSansPlan() : super(ApiEvents());

  @override
  Future<PlanSalle?> getPlanSalle(int salleId) =>
      Future.error(StateError('Plan 3.svg introuvable'));
}

void _taillePortrait(WidgetTester tester, {bool paysage = false}) {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize =
      paysage ? const Size(2340, 1080) : const Size(1080, 2340);
  addTearDown(tester.view.reset);
}

void main() {
  group('CarteSalle', () {
    late List<String> choisies;

    Future<void> afficher(WidgetTester tester, {String? active}) async {
      choisies = [];
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: SizedBox(
            width: 600,
            height: 600,
            child: CarteSalle(
              plan: _plan,
              zones: _plan.zonesDe(TypeLigne.voie),
              zoneActive: active,
              onZoneChoisie: choisies.add,
            ),
          ),
        ),
      ));
      await tester.pump(); // cadrage initial (post-frame)
    }

    testWidgets('affiche uniquement les zones de la discipline',
        (tester) async {
      await afficher(tester, active: 'R2');
      expect(_zone('R1'), findsOneWidget);
      expect(_zone('R2'), findsOneWidget);
      expect(_zone('S1'), findsNothing);
      expect(find.bySemanticsLabel('Relais 1'), findsOneWidget);
      expect(
        tester.getSemantics(_zone('R2')),
        matchesSemantics(
            label: 'Relais 2',
            isButton: true,
            isSelected: true,
            hasSelectedState: true,
            hasTapAction: true),
      );
    });

    testWidgets('un toucher sur une zone la sélectionne', (tester) async {
      await afficher(tester);
      await tester.tap(_zone('R2'), warnIfMissed: false);
      expect(choisies, ['R2']);

      // toucher hors de toute zone : rien
      await tester.tapAt(
          tester.getTopLeft(find.byType(CarteSalle)) + const Offset(300, 300));
      expect(choisies, ['R2']);
    });

    testWidgets('le cadrage initial zoome sur le dessin', (tester) async {
      await afficher(tester);
      // dessin 100..900 (+ marge) dans un viewBox de 1000 : zoom > 1
      final ecart =
          tester.getCenter(_zone('R2')) - tester.getCenter(_zone('R1'));
      expect(ecart.dx, greaterThan(600 * 0.4 * 1.05));
    });

    testWidgets('zoom par boutons et déplacement', (tester) async {
      await afficher(tester);
      final taille = tester.getRect(_zone('R1')).width;

      await tester.tap(find.byTooltip('Zoomer'));
      await tester.pumpAndSettle();
      expect(tester.getRect(_zone('R1')).width,
          closeTo(taille * CarteSalle.pasZoom, 0.01));

      final avant = tester.getCenter(_zone('R1'));
      await tester.drag(find.byType(InteractiveViewer), const Offset(50, 30));
      await tester.pumpAndSettle();
      expect(tester.getCenter(_zone('R1')), isNot(avant));

      await tester.tap(find.byTooltip('Recentrer le plan'));
      await tester.pumpAndSettle();
      expect(tester.getRect(_zone('R1')).width, closeTo(taille, 0.01));
    });

    // Emprise du dessin à l'écran, déduite de R1 (300, 300) et du rayon (10)
    Rect dessinAffiche(WidgetTester tester) {
      final pxParUnite = tester.getRect(_zone('R1')).width / 20;
      final r1 = tester.getCenter(_zone('R1'));
      final c = _plan.cadrage;
      return Rect.fromLTRB(
        r1.dx + (c.left - 300) * pxParUnite,
        r1.dy + (c.top - 300) * pxParUnite,
        r1.dx + (c.right - 300) * pxParUnite,
        r1.dy + (c.bottom - 300) * pxParUnite,
      );
    }

    testWidgets('le plan ne peut pas sortir de l\'écran', (tester) async {
      await afficher(tester);
      final ecran = tester.getRect(find.byType(CarteSalle));

      // Vue d'ensemble : le dessin reste entièrement visible
      for (final d in const [Offset(-3000, 0), Offset(3000, 3000)]) {
        await tester.drag(find.byType(InteractiveViewer), d);
        await tester.pumpAndSettle();
        final dessin = dessinAffiche(tester);
        expect(ecran.inflate(0.5).contains(dessin.topLeft), isTrue);
        expect(ecran.inflate(0.5).contains(dessin.bottomRight), isTrue);
      }

      // Dézoomé : idem
      await tester.tap(find.byTooltip('Dézoomer'));
      await tester.pumpAndSettle();
      await tester.drag(
          find.byType(InteractiveViewer), const Offset(-3000, -3000));
      await tester.pumpAndSettle();
      expect(
          ecran.inflate(0.5).contains(dessinAffiche(tester).topLeft), isTrue);

      // Zoomé : le dessin recouvre toujours l'écran
      await tester.tap(find.byTooltip('Recentrer le plan'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byTooltip('Zoomer'));
        await tester.pumpAndSettle();
      }
      for (final d in const [Offset(3000, 3000), Offset(-6000, -6000)]) {
        await tester.drag(find.byType(InteractiveViewer), d);
        await tester.pumpAndSettle();
        expect(
            dessinAffiche(tester).inflate(0.5).contains(ecran.topLeft), isTrue);
        expect(dessinAffiche(tester).inflate(0.5).contains(ecran.bottomRight),
            isTrue);
      }
    });

    testWidgets('les zones restent cliquables après zoom', (tester) async {
      await afficher(tester);
      await tester.tap(find.byTooltip('Zoomer'));
      await tester.pumpAndSettle();
      await tester.tap(_zone('R1'), warnIfMissed: false);
      await tester.tap(_zone('R2'), warnIfMissed: false);
      expect(choisies, ['R1', 'R2']);
    });
  });

  group('Écran de sélection des ouvertures', () {
    Future<SeanceDetailViewModel> ouvrir(WidgetTester tester,
        {ApiService? api}) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(Provider<ApiService>(
          create: (_) => api ?? MockApiService(ApiEvents()),
          child: const MaterialApp(home: SeanceDetailScreen(salleId: 1)),
        ));
        // chargement réel des assets (data.json, plan SVG)
        for (var i = 0;
            i < 100 &&
                find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
            i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
        }
      });
      await tester.pumpAndSettle();
      return tester
          .element(find.byType(LigneTable))
          .read<SeanceDetailViewModel>();
    }

    List<Ligne> lignesAffichees(WidgetTester tester) =>
        tester.widget<LigneTable>(find.byType(LigneTable)).lignes;

    testWidgets('plan → R7 → liste → plan : R7 toujours actif', (tester) async {
      _taillePortrait(tester);
      final vm = await ouvrir(tester);
      expect(find.byType(CarteSalle), findsOneWidget);
      expect(find.text('Carte 2D (à venir)'), findsNothing);

      await tester.tap(_zone('R7'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(vm.zoneActive, 'R7');
      expect(find.textContaining('Relais 7 ·'), findsOneWidget);
      expect(lignesAffichees(tester), isNotEmpty);
      expect(lignesAffichees(tester).every((l) => l.zoneId == 'R7'), isTrue);

      await tester.tap(find.byIcon(Icons.list));
      await tester.pumpAndSettle();
      expect(find.byType(CarteSalle), findsNothing);
      expect(lignesAffichees(tester).length, vm.lignesFiltrees.length);

      await tester.tap(find.byIcon(Icons.map_outlined));
      await tester.pumpAndSettle();
      expect(vm.zoneActive, 'R7');
      expect(
          tester.getSemantics(_zone('R7')),
          matchesSemantics(
              label: 'Relais 7',
              isButton: true,
              isSelected: true,
              hasSelectedState: true,
              hasTapAction: true));
      expect(lignesAffichees(tester).every((l) => l.zoneId == 'R7'), isTrue);
    });

    testWidgets('changement Voie / Bloc', (tester) async {
      _taillePortrait(tester, paysage: true);
      final vm = await ouvrir(tester);
      expect(_zone('R7'), findsOneWidget);

      await tester.tap(find.text('Bloc'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('zone-R7')), findsNothing);
      expect(vm.zonesVisibles.every((z) => z.type == TypeLigne.bloc), isTrue);
      for (final z in vm.zonesVisibles) {
        expect(_zone(z.id), findsOneWidget);
      }
      expect(lignesAffichees(tester).every((l) => l.zoneId == vm.zoneActive),
          isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets("le plan en erreur affiche un message et la liste reste là",
        (tester) async {
      _taillePortrait(tester);
      await ouvrir(tester, api: _ApiSansPlan());
      expect(find.text("Impossible d'afficher le plan de la salle."),
          findsOneWidget);
      expect(find.textContaining('introuvable'), findsOneWidget);
      expect(lignesAffichees(tester), isNotEmpty);
    });
  });
}
