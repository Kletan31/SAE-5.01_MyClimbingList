import 'package:flutter/material.dart';

class TagOuverture extends StatelessWidget {
  final String valeur;
  final String couleur;
  final String? couleurBordure;
  final double tailleTexte;
  final double radius;
  final TextStyle? styleTexte; // complète le style par défaut (gras, italique…)
  final bool fond; // permet d'afficher ou non la couleur de fond

  const TagOuverture(
      {required this.valeur,
      this.couleur = "#323232",
      this.couleurBordure,
      this.tailleTexte = 12,
      this.radius = 5,
      this.styleTexte,
      this.fond = true});
      

  Color _depuisHex(String valeurHex) {
    final hex = valeurHex.replaceFirst('#', '');
    return Color(int.parse(hex.length == 6 ? 'FF$hex' : hex, radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final couleurFond = _depuisHex(couleur);
    final bordure = _depuisHex(couleurBordure ?? couleur);
    final tailleTexte = this.tailleTexte;
    final radius = this.radius;
    final fond = this.fond;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      decoration: BoxDecoration(
        color: fond ? couleurFond : null,
        border: Border.all(color: bordure),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Text(
        valeur,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: tailleTexte, color: fond ? Colors.white : bordure)
            .merge(styleTexte),
      ),
    );
  }
}
