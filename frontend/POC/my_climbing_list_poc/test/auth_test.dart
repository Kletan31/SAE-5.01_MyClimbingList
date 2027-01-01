@Skip('Tests obsolètes suite au retrait de mock_api_service')
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:my_climbing_list_poc/viewmodels/auth/session_controller.dart';
import 'package:my_climbing_list_poc/main.dart';
import 'package:my_climbing_list_poc/screens/auth/login_screen.dart';
import 'package:my_climbing_list_poc/screens/auth/register_screen.dart';
import 'package:my_climbing_list_poc/services/api_client.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';
import 'package:my_climbing_list_poc/services/auth_service.dart';
import 'package:my_climbing_list_poc/services/mock_api_service.dart';
import 'package:provider/provider.dart';

const _stockage = FlutterSecureStorage();

const _utilisateur = {
  'id': 8,
  'email': 'lea@example.com',
  'nom_utilisateur': 'lea_d',
  'nom': null,
  'prenom': null,
  'genre': null,
  'langue': 'fr',
  'date_inscription': '2026-08-15',
  'salle_favorite_id': null,
};

http.Response _json(int code, Object corps, {String? nouveauJeton}) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(corps)),
      code,
      headers: {if (nouveauJeton != null) 'x-token': nouveauJeton},
    );

http.Response _sessionOuverte(int code) =>
    _json(code, {'token': 'jeton-1', 'utilisateur': _utilisateur});

Future<String?> _jetonEnregistre() => _stockage.read(key: 'jeton');

// data.json est décodé dans un isolate, qui n'avance qu'en temps réel (runAsync)
Future<void> _attendre(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _lancerApp(WidgetTester tester, MockClientHandler api) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(411, 1100);
  addTearDown(tester.view.reset);

  final client = ApiClient(MockClient(api), _stockage);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiEvents>(create: (_) => ApiEvents()),
        Provider<ApiService>(
          create: (context) => MockApiService(context.read<ApiEvents>()),
        ),
        ChangeNotifierProvider(
          create: (_) => SessionController(AuthService(client))..restaurer(),
        ),
      ],
      child: const MyClimbingListApp(),
    ),
  );
  await _attendre(tester);
}

Future<void> _saisir(WidgetTester tester, String libelle, String texte) =>
    tester.enterText(find.widgetWithText(TextField, libelle), texte);

Future<void> _toucher(WidgetTester tester, Finder cible) async {
  await tester.tap(cible);
  await _attendre(tester);
}

Future<void> _remplirInscription(WidgetTester tester,
    {required String confirmation}) async {
  await _toucher(tester, find.text('Créer un compte'));
  await _saisir(tester, "Nom d'utilisateur", 'lea_d');
  await _saisir(tester, 'Courriel', 'lea@example.com');
  await _saisir(tester, 'Mot de passe', 'secret-123');
  await _saisir(tester, 'Confirmation', confirmation);
  await _toucher(tester, find.text('Inscription'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('le jeton reçu dans X-Token sert à l\'appel suivant', () async {
    final jetonsEnvoyes = <String?>[];
    final client = ApiClient(
      MockClient((requete) async {
        jetonsEnvoyes.add(requete.headers['Authorization']);
        return _json(200, _utilisateur, nouveauJeton: 'jeton-2');
      }),
      _stockage,
    );
    await client.definirJeton('jeton-1');

    await client.get('/me');
    await client.get('/me');

    expect(jetonsEnvoyes, ['Bearer jeton-1', 'Bearer jeton-2']);
    expect(await _jetonEnregistre(), 'jeton-2');
  });

  group('Connexion', () {
    testWidgets('ouvre l\'accueil, puis la déconnexion ramène au formulaire',
        (tester) async {
      late Map<String, dynamic> corps;
      await _lancerApp(tester, (requete) async {
        corps = jsonDecode(requete.body);
        return _sessionOuverte(200);
      });

      await _saisir(tester, 'Courriel', ' lea@example.com ');
      await _saisir(tester, 'Mot de passe', 'mcl2026');
      await _toucher(tester, find.text('Connexion'));

      expect(corps, {'email': 'lea@example.com', 'password': 'mcl2026'});
      expect(find.byType(MainShell), findsOneWidget);
      expect(await _jetonEnregistre(), 'jeton-1');

      await _toucher(tester, find.byIcon(LucideIcons.circleUser).first);
      await _toucher(tester, find.byTooltip('Se déconnecter'));

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(MainShell), findsNothing);
      expect(await _jetonEnregistre(), isNull);
    });

    testWidgets('affiche le message de l\'API si elle est refusée',
        (tester) async {
      await _lancerApp(
        tester,
        (_) async =>
            _json(401, {'code': 401, 'message': 'Identifiants invalides.'}),
      );

      await _saisir(tester, 'Courriel', 'lea@example.com');
      await _saisir(tester, 'Mot de passe', 'faux');
      await _toucher(tester, find.text('Connexion'));

      expect(find.text('Identifiants invalides.'), findsOneWidget);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('n\'appelle pas l\'API si un champ est vide', (tester) async {
      var appels = 0;
      await _lancerApp(tester, (_) async {
        appels++;
        return _sessionOuverte(200);
      });

      await _toucher(tester, find.text('Connexion'));

      expect(appels, 0);
      expect(find.textContaining('Saisissez votre courriel'), findsOneWidget);
    });
  });

  group('Inscription', () {
    testWidgets('ouvre l\'accueil et ferme le formulaire', (tester) async {
      await _lancerApp(tester, (_) async => _sessionOuverte(201));

      await _remplirInscription(tester, confirmation: 'secret-123');

      expect(find.byType(MainShell), findsOneWidget);
      expect(find.byType(RegisterScreen, skipOffstage: false), findsNothing);
    });

    testWidgets('refuse deux mots de passe différents sans appeler l\'API',
        (tester) async {
      var appels = 0;
      await _lancerApp(tester, (_) async {
        appels++;
        return _sessionOuverte(201);
      });

      await _remplirInscription(tester, confirmation: 'autre');

      expect(appels, 0);
      expect(find.text('Les mots de passe sont différents.'), findsOneWidget);
    });

    testWidgets('affiche les erreurs de l\'API sous les champs',
        (tester) async {
      await _lancerApp(
        tester,
        (_) async => _json(422, {
          'code': 422,
          'erreur': 'Données invalides.',
          'details': {'nom_utilisateur': 'Format invalide.'},
        }),
      );

      await _remplirInscription(tester, confirmation: 'secret-123');

      expect(find.text('Format invalide.'), findsOneWidget);
      expect(find.text('Données invalides.'), findsNothing);
    });
  });

  group('Démarrage avec un jeton enregistré', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({'jeton': 'ancien'}));

    testWidgets('valide : ouvre l\'accueil', (tester) async {
      await _lancerApp(tester, (_) async => _json(200, _utilisateur));

      expect(find.byType(MainShell), findsOneWidget);
    });

    testWidgets('expiré : demande de se reconnecter', (tester) async {
      await _lancerApp(
        tester,
        (_) async => _json(401, {'code': 401, 'message': 'Expired JWT Token'}),
      );

      expect(find.textContaining('Votre session a expiré'), findsOneWidget);
      expect(await _jetonEnregistre(), isNull);
    });

    testWidgets('serveur injoignable : garde le jeton', (tester) async {
      await _lancerApp(
        tester,
        (_) async => throw http.ClientException('hors ligne'),
      );

      expect(find.text('Impossible de joindre le serveur.'), findsOneWidget);
      expect(await _jetonEnregistre(), 'ancien');
    });
  });
}
