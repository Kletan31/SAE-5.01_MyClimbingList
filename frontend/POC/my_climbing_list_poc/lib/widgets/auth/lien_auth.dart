import 'package:flutter/material.dart';

class LienAuth extends StatelessWidget {
  final String libelle;
  final VoidCallback onPressed;
  final double taille;

  const LienAuth({
    super.key,
    required this.libelle,
    required this.onPressed,
    this.taille = 13,
  });

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          minimumSize: const Size(0, 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(fontSize: taille, fontWeight: FontWeight.bold),
        ),
        child: Text(libelle, textAlign: TextAlign.center),
      );
}
