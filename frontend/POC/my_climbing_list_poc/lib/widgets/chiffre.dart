import 'package:flutter/material.dart';

// Une valeur mise en avant avec son libellé dessous : "12 / Montées"
class Chiffre extends StatelessWidget {
  final String valeur, label;
  final double taille;
  const Chiffre({
    super.key,
    required this.valeur,
    required this.label,
    this.taille = 16,
  });

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(valeur,
            style: TextStyle(fontSize: taille, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ]);
}
