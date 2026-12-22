import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:my_climbing_list_poc/controllers/langue_controller.dart';
import 'package:my_climbing_list_poc/theme/app_theme.dart';
import 'package:my_climbing_list_poc/widgets/auth/selecteur_langue.dart';

/// Mise en page commune aux écrans de connexion, d'inscription et de contact.
///
/// [enfants] est le contenu propre à l'écran, [liens] les raccourcis affichés
/// sous le séparateur.
class AuthLayout extends StatelessWidget {
  final String titre;
  final List<Widget> enfants;
  final List<Widget> liens;

  const AuthLayout({
    super.key,
    required this.titre,
    required this.enfants,
    this.liens = const [],
  });

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.light;

    return Theme(
      data: theme,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: DecoratedBox(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: const AssetImage('assets/images/connexion/background.jpg'),
              fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(
                theme.colorScheme.surface.withValues(alpha: 0.1),
                BlendMode.srcOver,
              ),
            ),
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  SvgPicture.asset(
                    'assets/images/connexion/logo-altissimo-top-ms-v2018-noir.svg',
                    height: 104,
                    semanticsLabel: 'Altissimo',
                  ),
                  const SizedBox(height: 48),
                  Center(
                    child: _Carte(titre: titre, enfants: enfants, liens: liens),
                  ),
                  const SizedBox(height: 32),
                  Center(
                    child: SelecteurLangue(
                      onChanged: const LangueController().changerLangue,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  'Image\n2020 Clavel Mathieu ©',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Carte extends StatelessWidget {
  final String titre;
  final List<Widget> enfants;
  final List<Widget> liens;

  const _Carte({
    required this.titre,
    required this.enfants,
    required this.liens,
  });

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      padding: const EdgeInsets.fromLTRB(30, 20, 30, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            blurStyle: BlurStyle.outer,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            titre,
            textAlign: TextAlign.center,
            style: textes.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          ...enfants,
          const Divider(height: 40, color: Colors.black38),
          for (final lien in liens) Center(child: lien),
          const SizedBox(height: 12),
          Text(
            'My Climbing List v3.0-bêta\nPowered by Altissimo ®',
            textAlign: TextAlign.center,
            style: textes.bodySmall?.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}
