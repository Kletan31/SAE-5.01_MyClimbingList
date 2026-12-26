import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_climbing_list_poc/screens/account_screen.dart';
import 'package:my_climbing_list_poc/screens/auth/login_screen.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';
import 'package:my_climbing_list_poc/services/mock_api_service.dart';
import 'package:my_climbing_list_poc/viewmodels/parametres_viewmodel.dart';
import 'package:provider/provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ParametresViewModel', () {
    late ApiService api;
    late ParametresViewModel vm;

    setUp(() async {
      final events = ApiEvents();
      api = MockApiService(events);
      vm = ParametresViewModel(api, events);
      await vm.charger();
    });
    tearDown(() => vm.dispose());

    test('refermer un champ annule sa saisie', () {
      vm.basculerEdition(ChampCompte.nom);
      expect(vm.modifie, isFalse);
      vm.saisir(ChampCompte.nom, 'Durand');
      expect(vm.modifie, isTrue);
      vm.basculerEdition(ChampCompte.nom);
      expect(vm.modifie, isFalse);
      expect(vm.saisie(ChampCompte.nom), 'Dupont');
    });

    test('enregistre les champs modifiés', () async {
      vm.saisir(ChampCompte.nom, ' Le Goff ');
      vm.saisir(ChampCompte.genre, 'X');
      expect(await vm.enregistrer(), isNull);
      final user = await api.getUser(idUtilisateurCourant);
      expect(user!.nom, 'Le Goff');
      expect(user.genre, 'X');
      expect(user.prenom, 'Léa');
      expect(vm.enEdition(ChampCompte.nom), isFalse);
    });

    test('refuse une saisie invalide ou déjà prise et la conserve', () async {
      for (final (champ, texte) in [
        (ChampCompte.mail, 'pas-un-mail'),
        (ChampCompte.mail, 'xouxou@example.com'),
        (ChampCompte.nomUtilisateur, 'ab'),
        (ChampCompte.nomUtilisateur, 'léa d'),
        (ChampCompte.nomUtilisateur, 'xouxou'),
      ]) {
        vm.saisir(champ, texte);
        expect(await vm.enregistrer(), isNotNull, reason: texte);
        expect(vm.saisie(champ), texte);
        vm.basculerEdition(champ);
      }
      final user = await api.getUser(idUtilisateurCourant);
      expect(user!.nomUtilisateur, 'lea_d');
    });
  });

  group('AccountScreen', () {
    late ApiService api;

    Future<void> ouvrir(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final events = ApiEvents();
      api = MockApiService(events);
      await tester.runAsync(() => api.getUsers()); // charge data.json
      await tester.pumpWidget(MultiProvider(
        providers: [
          Provider<ApiEvents>.value(value: events),
          Provider<ApiService>.value(value: api),
        ],
        child: const MaterialApp(home: AccountScreen()),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('modifie le nom puis confirme par un message', (tester) async {
      await ouvrir(tester);
      expect(find.text('Membre depuis le : 01 Aug 2026'), findsOneWidget);
      expect(find.text('Sauvegarder'), findsNothing);

      await tester.tap(find.byTooltip('Modifier').at(2));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Durand');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sauvegarder'));
      await tester.pumpAndSettle();

      expect(find.text('Modifications prises en compte'), findsOneWidget);
      expect(find.text('Durand'), findsOneWidget);
      expect(find.text('Sauvegarder'), findsNothing);
    });

    testWidgets('supprime le compte seulement avec le bon pseudo',
        (tester) async {
      await ouvrir(tester);
      await tester.tap(find.text('Suppression du compte'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'autre');
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      expect(find.text('Pseudo incorrect'), findsOneWidget);
      expect(await api.getUser(idUtilisateurCourant), isNotNull);

      await tester.enterText(find.byType(TextField), 'lea_d');
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      expect(await api.getUser(idUtilisateurCourant), isNull);
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });
}
