import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_climbing_list_poc/controllers/auth/session_controller.dart';
import 'package:my_climbing_list_poc/main.dart';
import 'package:my_climbing_list_poc/services/api_client.dart';
import 'package:my_climbing_list_poc/services/auth_service.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('sans jeton, l\'application s\'ouvre sur la connexion',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final client = ApiClient(
      MockClient((_) async => http.Response('', 500)),
      const FlutterSecureStorage(),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => SessionController(AuthService(client))..restaurer(),
        child: const MyClimbingListApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Climbing List'), findsOneWidget);
    expect(find.text('Connexion'), findsOneWidget);
  });
}
