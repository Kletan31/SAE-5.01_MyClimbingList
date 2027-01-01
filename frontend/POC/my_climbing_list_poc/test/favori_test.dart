@Skip('Tests obsolètes suite au retrait de mock_api_service')
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_climbing_list_poc/models/plan_salle_model.dart';
import 'package:my_climbing_list_poc/screens/seance/seance_screen.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';
import 'package:my_climbing_list_poc/services/mock_api_service.dart';
import 'package:my_climbing_list_poc/viewmodels/seance/seance_detail_viewmodel.dart';
import 'package:my_climbing_list_poc/viewmodels/seance/seance_viewmodel.dart';
import 'package:my_climbing_list_poc/widgets/tab_navigator.dart';
import 'package:provider/provider.dart';

const _user = 1;
const _montaudran = 1;
const _grabels = 2;

/// Mock sans plan 2D, pour que le détail s'affiche vite dans les tests d'écran.
class _ApiSansPlan extends MockApiService {
  _ApiSansPlan(super.events);

  @override
  Future<PlanSalle?> getPlanSalle(int salleId) async => null;
}

class _ApiFavoriEnPanne extends MockApiService {
  _ApiFavoriEnPanne() : super(ApiEvents());

  @override
  Future<void> setFavori({required int userId, required int? salleId}) =>
      Future.error(StateError('serveur indisponible'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MockApiService', () {
    test('aucune salle favorite au départ', () async {
      expect(await MockApiService(ApiEvents()).getFavori(userId: _user), isNull);
    });

    test('une seule salle favorite : la nouvelle remplace l\'ancienne',
        () async {
      final api = MockApiService(ApiEvents());
      await api.setFavori(userId: _user, salleId: _montaudran);
      await api.setFavori(userId: _user, salleId: _grabels);
      expect(await api.getFavori(userId: _user), _grabels);

      await api.setFavori(userId: _user, salleId: null);
      expect(await api.getFavori(userId: _user), isNull);
    });
  });

  group('SalleViewModel', () {
    test('l\'étoile bascule et une seule salle est favorite', () async {
      final events = ApiEvents();
      final api = MockApiService(events);
      final vm = SalleViewModel(api, events);
      await vm.charger();

      await vm.basculerFavori(_montaudran);
      await vm.basculerFavori(_grabels);
      expect(vm.estFavori(_grabels), isTrue);
      expect(vm.estFavori(_montaudran), isFalse);
      expect(await api.getFavori(userId: _user), _grabels);

      await vm.basculerFavori(_grabels);
      expect(vm.salleFavoriteId, isNull);
      expect(await api.getFavori(userId: _user), isNull);
      vm.dispose();
    });

    test('l\'étoile revient en arrière si l\'API échoue', () async {
      final api = _ApiFavoriEnPanne();
      final vm = SalleViewModel(api, ApiEvents());
      await vm.charger();

      await expectLater(vm.basculerFavori(_montaudran), throwsStateError);
      expect(vm.salleFavoriteId, isNull);
      vm.dispose();
    });

    test('suit un changement fait depuis le détail', () async {
      final events = ApiEvents();
      final api = MockApiService(events);
      final liste = SalleViewModel(api, events);
      await liste.charger();

      final detail = SeanceDetailViewModel(api, _grabels);
      await detail.charger();
      expect(detail.favori, isFalse);
      await detail.basculerFavori();

      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(liste.estFavori(_grabels), isTrue);
      liste.dispose();
    });
  });

  group('Écran Séances', () {
    late ApiEvents events;
    late MockApiService api;
    late ValueNotifier<bool> ongletActif;

    setUp(() {
      events = ApiEvents();
      api = _ApiSansPlan(events);
      ongletActif = ValueNotifier(false);
    });

    Future<void> attendre(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(const Duration(milliseconds: 400));
      }
    }

    Future<void> afficher(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MultiProvider(
        providers: [
          Provider<ApiEvents>.value(value: events),
          Provider<ApiService>.value(value: api),
        ],
        child: MaterialApp(
          home: TabNavigator(
            navigatorKey: GlobalKey<NavigatorState>(),
            titre: 'Séances',
            racine: const SeanceScreen(),
            actif: ongletActif,
          ),
        ),
      ));
      await attendre(tester);
    }

    Future<void> arriverSurOnglet(WidgetTester tester) async {
      ongletActif.value = false;
      ongletActif.value = true;
      await attendre(tester);
    }

    testWidgets('sans favori, la liste de toutes les salles reste affichée',
        (tester) async {
      await afficher(tester);
      await arriverSurOnglet(tester);

      expect(find.text('Montaudran'), findsOneWidget);
      expect(find.text('Liste'), findsNothing);
    });

    testWidgets('l\'étoile se remplit et une seule salle est favorite',
        (tester) async {
      await afficher(tester);
      final etoiles = find.byIcon(Icons.star_border);
      final nbSalles = tester.widgetList(etoiles).length;

      await tester.tap(etoiles.at(0));
      await attendre(tester);
      await tester.tap(find.byIcon(Icons.star_border).at(0));
      await attendre(tester);

      expect(find.byIcon(Icons.star), findsOneWidget);
      expect(find.byIcon(Icons.star_border), findsNWidgets(nbSalles - 1));
      expect(await tester.runAsync(() => api.getFavori(userId: _user)),
          _grabels);
    });

    testWidgets('le favori s\'ouvre à chaque arrivée sur l\'onglet',
        (tester) async {
      await tester
          .runAsync(() => api.setFavori(userId: _user, salleId: _grabels));
      await afficher(tester);
      expect(find.text('Liste'), findsNothing,
          reason: 'onglet pas encore affiché');

      await arriverSurOnglet(tester);
      expect(find.text('Liste'), findsOneWidget);
      expect(find.text('Grabels'), findsOneWidget);

      await tester.tap(find.text('Liste'));
      await attendre(tester);
      expect(find.text('Liste'), findsNothing);
      expect(find.text('Montaudran'), findsOneWidget);

      await arriverSurOnglet(tester);
      expect(find.text('Liste'), findsOneWidget);
    });
  });
}
