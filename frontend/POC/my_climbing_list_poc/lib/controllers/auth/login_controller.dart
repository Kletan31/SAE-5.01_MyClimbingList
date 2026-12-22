import 'package:flutter/widgets.dart';

/// Saisie et actions de l'écran de connexion.
class LoginController {
  final nomUtilisateur = TextEditingController();
  final motDePasse = TextEditingController();

  /// Renvoie true si l'utilisateur est connecté.
  // TODO(auth): mock qui accepte tout, à remplacer par POST /auth/login et le
  // stockage du jeton.
  Future<bool> seConnecter() async => true;

  // TODO(auth): POST /auth/password-reset.
  Future<void> reinitialiserMotDePasse() async {}

  void dispose() {
    nomUtilisateur.dispose();
    motDePasse.dispose();
  }
}
