import 'package:flutter/widgets.dart';
import 'package:my_climbing_list_poc/controllers/auth/session_controller.dart';
import 'package:my_climbing_list_poc/services/api_exception.dart';

/// Saisie et actions de l'écran de connexion.
class LoginController extends ChangeNotifier {
  final SessionController _session;
  bool _disposed = false;

  LoginController(this._session) {
    erreur = _session.message;
  }

  final email = TextEditingController();
  final motDePasse = TextEditingController();

  bool chargement = false;
  String? erreur;

  Future<void> seConnecter() async {
    if (chargement) return;

    final emailSaisi = email.text.trim();
    if (emailSaisi.isEmpty || motDePasse.text.isEmpty) {
      erreur = 'Saisissez votre courriel et votre mot de passe.';
      notifyListeners();
      return;
    }

    chargement = true;
    erreur = null;
    notifyListeners();
    try {
      await _session.connecter(emailSaisi, motDePasse.text);
    } on ApiException catch (e) {
      erreur = e.message;
    } finally {
      chargement = false;
      if (!_disposed) notifyListeners();
    }
  }

  // TODO(auth): POST /auth/password-reset, pas encore disponible dans l'API.
  Future<void> reinitialiserMotDePasse() async {}

  @override
  void dispose() {
    _disposed = true;
    email.dispose();
    motDePasse.dispose();
    super.dispose();
  }
}
