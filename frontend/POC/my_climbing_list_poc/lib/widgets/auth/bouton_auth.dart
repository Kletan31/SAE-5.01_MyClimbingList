import 'package:flutter/material.dart';

class BoutonAuth extends StatelessWidget {
  final String libelle;
  final VoidCallback onPressed;

  const BoutonAuth({super.key, required this.libelle, required this.onPressed});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Center(
          child: FilledButton(
            onPressed: onPressed,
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
