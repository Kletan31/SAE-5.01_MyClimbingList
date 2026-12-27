import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/controllers/auth/session_controller.dart';
import 'package:my_climbing_list_poc/main.dart';
import 'package:my_climbing_list_poc/screens/auth/login_screen.dart';
import 'package:provider/provider.dart';

/// Racine de l'application : affiche la connexion ou l'accueil selon la session.
///
/// Doit rester la première page du Navigator racine : si elle est remplacée,
/// la déconnexion ne ramène plus à l'écran de connexion.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final SessionController _session;

  @override
  void initState() {
    super.initState();
    _session = context.read<SessionController>();
    _session.addListener(_fermerPagesOuvertes);
  }

  @override
  void dispose() {
    _session.removeListener(_fermerPagesOuvertes);
    super.dispose();
  }

  // Ferme les pages ouvertes par-dessus, par exemple l'inscription
  void _fermerPagesOuvertes() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();

    switch (session.etat) {
      case EtatSession.chargement:
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      case EtatSession.deconnecte:
        return const LoginScreen();
      case EtatSession.connecte:
        return const MainShell();
    }
  }
}
