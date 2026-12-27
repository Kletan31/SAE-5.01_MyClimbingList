import 'package:flutter/foundation.dart';
import 'package:my_climbing_list_poc/models/user_model.dart';
import 'package:my_climbing_list_poc/services/api_exception.dart';
import 'package:my_climbing_list_poc/services/auth_service.dart';

enum EtatSession { chargement, deconnecte, connecte }

/// Session de l'utilisateur, partagée par toute l'application.
///
/// Les erreurs de connexion et d'inscription sont transmises à l'appelant
/// (ApiException) pour être affichées dans son formulaire.
class SessionController extends ChangeNotifier {
  static const _messageExpiration =
      'Votre session a expiré, veuillez vous reconnecter.';

  final AuthService _auth;

  SessionController(this._auth) {
    _auth.ecouterExpiration(() => _fermer(message: _messageExpiration));
  }

  EtatSession etat = EtatSession.chargement;
  User? utilisateur;

  /// Raison du retour à l'écran de connexion, null si elle est volontaire.
  String? message;

  // Au démarrage : reprend la session enregistrée sur le téléphone
  Future<void> restaurer() async {
    try {
      final user = await _auth.restaurer();
      if (user == null) {
        _fermer();
      } else {
        _ouvrir(user);
      }
    } on ApiException catch (e) {
      // Un 401 a déjà fermé la session avec le message d'expiration
      if (e.code != 401) _fermer(message: e.message);
    }
  }

  Future<void> connecter(String email, String motDePasse) async {
    final user = await _auth.connecter(email, motDePasse);
    _ouvrir(user);
  }

  Future<void> inscrire({
    required String nomUtilisateur,
    required String email,
    required String motDePasse,
  }) async {
    final user = await _auth.inscrire(
      nomUtilisateur: nomUtilisateur,
      email: email,
      motDePasse: motDePasse,
    );
    _ouvrir(user);
  }

  Future<void> deconnecter() async {
    await _auth.deconnecter();
    _fermer();
  }

  void _ouvrir(User user) {
    utilisateur = user;
    message = null;
    etat = EtatSession.connecte;
    notifyListeners();
  }

  void _fermer({String? message}) {
    utilisateur = null;
    this.message = message;
    etat = EtatSession.deconnecte;
    notifyListeners();
  }
}
