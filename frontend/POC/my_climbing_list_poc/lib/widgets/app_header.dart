import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../screens/profile/profile_screen.dart';

class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool retour; // affiche « < Retour » à gauche
  final bool boutonProfil; // false sur la page Profil elle-même
  const AppHeader({
    super.key,
    required this.title,
    this.retour = false,
    this.boutonProfil = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return AppBar(
      centerTitle: true,
      leadingWidth: retour ? 100 : null,
      leading: retour
          ? TextButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.onSurface),
              icon: const Icon(LucideIcons.chevronLeft, size: 20),
              label: const Text('Retour'),
            )
          : null,
      title: Transform(
        alignment: Alignment.center,
        transform: Matrix4.skewX(-0.3),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          color: accent,
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
      actions: [
        if (boutonProfil)
          IconButton(
            icon: const Icon(LucideIcons.circleUser),
            iconSize: 28,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
      ],
    );
  }
}
