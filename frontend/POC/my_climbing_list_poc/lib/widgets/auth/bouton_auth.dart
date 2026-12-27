import 'package:flutter/material.dart';

/// Bouton principal d'un formulaire, désactivé pendant le [chargement].
class BoutonAuth extends StatelessWidget {
  final String libelle;
  final VoidCallback onPressed;
  final bool chargement;

  const BoutonAuth({
    super.key,
    required this.libelle,
    required this.onPressed,
    this.chargement = false,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Center(
          child: FilledButton(
            onPressed: chargement ? null : onPressed,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              textStyle: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            child: Text(libelle),
          ),
        ),
      );
}
