import 'package:flutter/widgets.dart';

/// Saisie et actions de l'écran d'inscription.
class RegisterController {
  final nomUtilisateur = TextEditingController();
  final email = TextEditingController();
  final motDePasse = TextEditingController();
  final confirmation = TextEditingController();

  /// Renvoie true si le compte est créé et l'utilisateur connecté.
  // TODO(auth): mock qui accepte tout, à remplacer par la validation de la
  // saisie et POST /auth/register.
  Future<bool> sInscrire() async => true;

  void dispose() {
    nomUtilisateur.dispose();
    email.dispose();
    motDePasse.dispose();
    confirmation.dispose();
  }
}
