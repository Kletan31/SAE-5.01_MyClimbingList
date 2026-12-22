import 'package:flutter/material.dart';

class AuthLayout extends StatelessWidget {
  final String titre;
  final List<Widget> enfants;

  const AuthLayout({super.key, required this.titre, required this.enfants});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // logo
              Text(titre, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 24),
              ...enfants,
            ],
          ),
        ),
      );
}