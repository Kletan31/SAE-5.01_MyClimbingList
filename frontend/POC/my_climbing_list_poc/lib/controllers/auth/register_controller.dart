import 'package:flutter/widgets.dart';
import 'package:my_climbing_list_poc/controllers/auth/session_controller.dart';
import 'package:my_climbing_list_poc/services/api_exception.dart';

/// Saisie et actions de l'écran d'inscription.
class RegisterController extends ChangeNotifier {
  final SessionController _session;
  bool _disposed = false;

  RegisterController(this._session);

  final nomUtilisateur = TextEditingController();
  final email = TextEditingController();
  final motDePasse = TextEditingController();
  final confirmation = TextEditingController();

  bool chargement = false;
  String? erreur;

  /// Erreurs par champ, avec les noms de champs de l'API comme clés.
  Map<String, String> erreursChamps = {};

  Future<void> sInscrire() async {
    if (chargement) return;

    erreur = null;
    erreursChamps = _verifierSaisie();
    if (erreursChamps.isNotEmpty) {
      notifyListeners();
      return;
    }

    chargement = true;
    notifyListeners();
    try {
      await _session.inscrire(
        nomUtilisateur: nomUtilisateur.text.trim(),
        email: email.text.trim(),
        motDePasse: motDePasse.text,
      );
    } on ApiException catch (e) {
      erreursChamps = e.details;
      // Avec un détail par champ, le message général n'apporte rien
      if (e.details.isEmpty) erreur = e.message;
    } finally {
      chargement = false;
      if (!_disposed) notifyListeners();
    }
  }

  // Évite un appel inutile ; l'API revérifie tout, dont les caractères du nom
  Map<String, String> _verifierSaisie() {
    final erreurs = <String, String>{};
    if (nomUtilisateur.text.trim().length < 3) {
      erreurs['nom_utilisateur'] = 'Au moins 3 caractères.';
    }
    if (!email.text.contains('@')) {
      erreurs['email'] = 'Adresse email invalide.';
    }
    if (motDePasse.text.length < 8) {
      erreurs['password'] = 'Au moins 8 caractères.';
    }
    if (confirmation.text != motDePasse.text) {
      erreurs['confirmation'] = 'Les mots de passe sont différents.';
    }
    return erreurs;
  }

  @override
  void dispose() {
    _disposed = true;
    nomUtilisateur.dispose();
    email.dispose();
    motDePasse.dispose();
    confirmation.dispose();
    super.dispose();
  }
}
