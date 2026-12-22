import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/controllers/auth/contact_controller.dart';
import 'package:my_climbing_list_poc/screens/auth/auth_layout.dart';
import 'package:my_climbing_list_poc/screens/auth/register_screen.dart';
import 'package:my_climbing_list_poc/widgets/auth/lien_auth.dart';

class ContactScreen extends StatelessWidget {
  final _controller = const ContactController();

  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context) => AuthLayout(
        titre: 'Contact',
        enfants: [
          const Text(
            'Nous vous répondrons dans les plus brefs délais.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          LienAuth(
            libelle: ContactController.emailSupport,
            taille: 15,
            onPressed: _controller.ecrireAuSupport,
          ),
        ],
        liens: [
          LienAuth(
            libelle: 'Identifiez-vous',
            onPressed: () => Navigator.of(context).pop(),
          ),
          LienAuth(
            libelle: 'Créer un compte',
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
            ),
          ),
        ],
      );
}
