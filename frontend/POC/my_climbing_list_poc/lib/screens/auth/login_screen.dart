import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/controllers/auth/login_controller.dart';
import 'package:my_climbing_list_poc/main.dart';
import 'package:my_climbing_list_poc/screens/auth/auth_layout.dart';
import 'package:my_climbing_list_poc/screens/auth/contact_screen.dart';
import 'package:my_climbing_list_poc/screens/auth/register_screen.dart';
import 'package:my_climbing_list_poc/widgets/auth/bouton_auth.dart';
import 'package:my_climbing_list_poc/widgets/auth/champ_auth.dart';
import 'package:my_climbing_list_poc/widgets/auth/lien_auth.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _controller = LoginController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _seConnecter() async {
    final connecte = await _controller.seConnecter();
    if (!connecte || !mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const MainShell()),
      (_) => false,
    );
  }

  void _ouvrir(Widget ecran) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => ecran));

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
                  autofillHints: const [AutofillHints.username],
                ),
                ChampAuth(
                  libelle: 'Mot de passe',
                  controller: _controller.motDePasse,
                  secret: true,
                  action: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onValider: _seConnecter,
                ),
              ],
            ),
          ),
          BoutonAuth(libelle: 'Connexion', onPressed: _seConnecter),
        ],
        liens: [
          LienAuth(
            libelle: 'Créer un compte',
            onPressed: () => _ouvrir(const RegisterScreen()),
          ),
          LienAuth(
            libelle: 'Mot de passe oublié ?',
            onPressed: _controller.reinitialiserMotDePasse,
          ),
          LienAuth(
            libelle: 'Contacter le support',
            onPressed: () => _ouvrir(const ContactScreen()),
          ),
        ],
      );
}
