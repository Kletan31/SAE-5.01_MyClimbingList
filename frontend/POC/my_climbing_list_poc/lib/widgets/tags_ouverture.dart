import 'package:flutter/material.dart';

class TagOuverture extends StatelessWidget {
  final String valeur;
  final String couleur;
  final double tailleTexte;
  final double radius;

  const TagOuverture(
      {required this.valeur,
      this.couleur = "#323232",
      this.tailleTexte = 12,
      this.radius = 5});

  @override
  Widget build(BuildContext context) {
    final hex = couleur.replaceFirst('#', '');
    final couleurFond = Color(
      int.parse(hex.length == 6 ? 'FF$hex' : hex, radix: 16),
    );
    final tailleTexte = this.tailleTexte;
    final raidus = this.radius;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      decoration: BoxDecoration(
        color: couleurFond,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Text(
        valeur,
        style: TextStyle(fontSize: tailleTexte, color: Colors.white),
      ),
    );
  }
}
