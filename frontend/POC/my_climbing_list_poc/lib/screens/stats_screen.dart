import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/widgets/poc_card.dart';

/// Contenu provisoire de l'onglet Stats, en attendant la vraie page.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: const [
          SizedBox(height: 20),
          PocCard(
              title: 'Donnée utilisateur',
              subtitle: 'POC en developement de la page account',
              icon: Icons.person_outline),
          SizedBox(height: 12),
        ]),
      );
}
