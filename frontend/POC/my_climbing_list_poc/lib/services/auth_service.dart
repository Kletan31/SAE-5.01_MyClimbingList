import 'package:my_climbing_list_poc/models/user_model.dart';
import 'package:my_climbing_list_poc/services/api_client.dart';

/// Appels d'authentification de l'API et conservation du jeton.
class AuthService {
  final ApiClient _client;

  AuthService(this._client);

  /// Appelle [rappel] quand l'API refuse le jeton de l'utilisateur connecté.
  void ecouterExpiration(void Function() rappel) {
    _client.onSessionExpiree = rappel;
  }

  // POST /auth/login
  Future<User> connecter(String email, String motDePasse) async {
    final reponse = await _client.post(
      '/auth/login',
      {'email': email, 'password': motDePasse},
      avecJeton: false,
    );
    return _ouvrirSession(reponse);
  }

  // POST /auth/register
  Future<User> inscrire({
    required String nomUtilisateur,
    required String email,
    required String motDePasse,
  }) async {
    final reponse = await _client.post(
      '/auth/register',
      {
        'nom_utilisateur': nomUtilisateur,
        'email': email,
        'password': motDePasse,
      },
      avecJeton: false,
    );
    return _ouvrirSession(reponse);
  }

  /// Utilisateur du jeton enregistré sur le téléphone, null s'il n'y en a pas.
  // GET /me
  Future<User?> restaurer() async {
    await _client.chargerJeton();
    if (!_client.aUnJeton) return null;
    final reponse = await _client.get('/me');
    return User.fromJson(reponse);
  }

  // L'API n'a pas de route de déconnexion : il suffit d'oublier le jeton.
  Future<void> deconnecter() => _client.effacerJeton();

  Future<User> _ouvrirSession(Map<String, dynamic> reponse) async {
    await _client.definirJeton(reponse['token']);
    return User.fromJson(reponse['utilisateur']);
  }
}
