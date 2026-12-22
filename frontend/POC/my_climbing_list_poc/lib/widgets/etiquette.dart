import 'package:flutter/material.dart';

// Petite pastille colorée : "1 en cours", "Voie", "7b+"...
class Etiquette extends StatelessWidget {
  final String texte;
  final Color couleur;
  const Etiquette({super.key, required this.texte, required this.couleur});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: couleur,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(texte,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold)),
      );
}
