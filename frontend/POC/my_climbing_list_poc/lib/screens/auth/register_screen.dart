import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/controllers/auth/register_controller.dart';
import 'package:my_climbing_list_poc/controllers/auth/session_controller.dart';
import 'package:my_climbing_list_poc/screens/auth/auth_layout.dart';
import 'package:my_climbing_list_poc/screens/auth/contact_screen.dart';
import 'package:my_climbing_list_poc/widgets/auth/bouton_auth.dart';
import 'package:my_climbing_list_poc/widgets/auth/champ_auth.dart';
import 'package:my_climbing_list_poc/widgets/auth/lien_auth.dart';
import 'package:my_climbing_list_poc/widgets/auth/message_erreur.dart';
import 'package:provider/provider.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) =>
            RegisterController(context.read<SessionController>()),
        child: const _RegisterView(),
      );
}

class _RegisterView extends StatelessWidget {
  const _RegisterView();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<RegisterController>();
    final erreur = controller.erreur;

    return AuthLayout(
      titre: 'My Climbing List',
      enfants: [
        AutofillGroup(
          child: Column(
            children: [
              ChampAuth(
                libelle: "Nom d'utilisateur",
                controller: controller.nomUtilisateur,
                autofillHints: const [AutofillHints.newUsername],
                erreur: controller.erreursChamps['nom_utilisateur'],
              ),
              ChampAuth(
                libelle: 'Courriel',
                controller: controller.email,
                clavier: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                erreur: controller.erreursChamps['email'],
              ),
              ChampAuth(
                libelle: 'Mot de passe',
                controller: controller.motDePasse,
                secret: true,
                autofillHints: const [AutofillHints.newPassword],
                erreur: controller.erreursChamps['password'],
              ),
              ChampAuth(
                libelle: 'Confirmation',
                controller: controller.confirmation,
                secret: true,
                action: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onValider: controller.sInscrire,
                erreur: controller.erreursChamps['confirmation'],
              ),
            ],
          ),
        ),
        if (erreur != null) MessageErreur(message: erreur),
        BoutonAuth(
          libelle: 'Inscription',
          onPressed: controller.sInscrire,
          chargement: controller.chargement,
        ),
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
}
