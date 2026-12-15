import 'package:flutter/material.dart';

/// Lance [basculer] et prévient l'utilisateur si le changement de salle
/// favorite échoue (l'étoile est déjà revenue à son état précédent).
Future<void> basculerFavori(
    BuildContext context, Future<void> Function() basculer) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await basculer();
  } catch (e) {
    debugPrint('Salle favorite non modifiée : $e');
    messenger.showSnackBar(const SnackBar(
        content: Text('Impossible de modifier la salle favorite')));
  }
}
