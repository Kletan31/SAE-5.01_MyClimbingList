import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/controllers/auth/register_controller.dart';
import 'package:my_climbing_list_poc/main.dart';
import 'package:my_climbing_list_poc/screens/auth/auth_layout.dart';
import 'package:my_climbing_list_poc/screens/auth/contact_screen.dart';
import 'package:my_climbing_list_poc/widgets/auth/bouton_auth.dart';
import 'package:my_climbing_list_poc/widgets/auth/champ_auth.dart';
import 'package:my_climbing_list_poc/widgets/auth/lien_auth.dart';

//TODO : ajouter vérification mot de passe égal dans les deux champs
// + notification mdp incorrect

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _controller = RegisterController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sInscrire() async {
    final connecte = await _controller.sInscrire();
    if (!connecte || !mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const MainShell()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
        titre: 'My Climbing List',
        enfants: [
          AutofillGroup(
            child: Column(
              children: [
                ChampAuth(
                  libelle: "Nom d'utilisateur",
                  controller: _controller.nomUtilisateur,
                  autofillHints: const [AutofillHints.newUsername],
                ),
                ChampAuth(
                  libelle: 'Courriel',
                  controller: _controller.email,
                  clavier: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                ),
                ChampAuth(
                  libelle: 'Mot de passe',
                  controller: _controller.motDePasse,
                  secret: true,
                  autofillHints: const [AutofillHints.newPassword],
                ),
                ChampAuth(
                  libelle: 'Confirmation',
                  controller: _controller.confirmation,
                  secret: true,
                  action: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  onValider: _sInscrire,
                ),
              ],
            ),
          ),
          BoutonAuth(libelle: 'Inscription', onPressed: _sInscrire),
        ],
        liens: [
          LienAuth(
            libelle: 'Identifiez-vous',
            onPressed: () => Navigator.of(context).pop(),
          ),
          LienAuth(
            libelle: 'Contacter le support',
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => const ContactScreen()),
            ),
          ),
        ],
      );
}
