import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/controllers/auth/login_controller.dart';
import 'package:my_climbing_list_poc/controllers/auth/session_controller.dart';
import 'package:my_climbing_list_poc/screens/auth/auth_layout.dart';
import 'package:my_climbing_list_poc/screens/auth/contact_screen.dart';
import 'package:my_climbing_list_poc/screens/auth/register_screen.dart';
import 'package:my_climbing_list_poc/widgets/auth/bouton_auth.dart';
import 'package:my_climbing_list_poc/widgets/auth/champ_auth.dart';
import 'package:my_climbing_list_poc/widgets/auth/lien_auth.dart';
import 'package:my_climbing_list_poc/widgets/auth/message_erreur.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) => LoginController(context.read<SessionController>()),
        child: const _LoginView(),
      );
}

class _LoginView extends StatelessWidget {
  const _LoginView();

  void _ouvrir(BuildContext context, Widget ecran) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => ecran));

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<LoginController>();
    final erreur = controller.erreur;

    return AuthLayout(
      titre: 'My Climbing List',
      enfants: [
        AutofillGroup(
          child: Column(
            children: [
              ChampAuth(
                libelle: "Nom d'utilisateur",
                controller: controller.email,
                clavier: TextInputType.emailAddress,
                autofillHints: const [
                  AutofillHints.username,
                  AutofillHints.email,
                ],
              ),
              ChampAuth(
                libelle: 'Mot de passe',
                controller: controller.motDePasse,
                secret: true,
                action: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onValider: controller.seConnecter,
              ),
            ],
          ),
        ),
        if (erreur != null) MessageErreur(message: erreur),
        BoutonAuth(
          libelle: 'Connexion',
          onPressed: controller.seConnecter,
          chargement: controller.chargement,
        ),
      ],
      liens: [
        LienAuth(
          libelle: 'Créer un compte',
          onPressed: () => _ouvrir(context, const RegisterScreen()),
        ),
        LienAuth(
          libelle: 'Mot de passe oublié ?',
          onPressed: controller.reinitialiserMotDePasse,
        ),
        LienAuth(
          libelle: 'Contacter le support',
          onPressed: () => _ouvrir(context, const ContactScreen()),
        ),
      ],
    );
  }
}
