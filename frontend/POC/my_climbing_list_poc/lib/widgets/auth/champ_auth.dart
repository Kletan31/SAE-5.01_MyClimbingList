import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class ChampAuth extends StatefulWidget {
  final String libelle;
  final TextEditingController controller;
  final bool secret;
  final TextInputType? clavier;
  final TextInputAction action;
  final Iterable<String>? autofillHints;
  final VoidCallback? onValider;
  final String? erreur;

  const ChampAuth({
    super.key,
    required this.libelle,
    required this.controller,
    this.secret = false,
    this.clavier,
    this.action = TextInputAction.next,
    this.autofillHints,
    this.onValider,
    this.erreur,
  });

  @override
  State<ChampAuth> createState() => _ChampAuthState();
}

class _ChampAuthState extends State<ChampAuth> {
  late bool _masque = widget.secret;

  OutlineInputBorder _bordure(Color couleur) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: couleur),
      );

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: widget.controller,
        obscureText: _masque,
        keyboardType: widget.clavier,
        textInputAction: widget.action,
        autofillHints: widget.autofillHints,
        autocorrect: false,
        enableSuggestions: !widget.secret,
        onSubmitted: (_) => widget.onValider?.call(),
        decoration: InputDecoration(
          labelText: widget.libelle,
          errorText: widget.erreur,
          errorMaxLines: 3,
          filled: true,
          fillColor: couleurs.surface,
          isDense: true,
          enabledBorder: _bordure(Colors.black26),
          focusedBorder: _bordure(couleurs.primary),
          errorBorder: _bordure(couleurs.error),
          focusedErrorBorder: _bordure(couleurs.error),
          suffixIcon: widget.secret
              ? IconButton(
                  tooltip: _masque
                      ? 'Afficher le mot de passe'
                      : 'Masquer le mot de passe',
                  icon: Icon(
                    _masque ? LucideIcons.eye : LucideIcons.eyeOff,
                    size: 20,
                    color: couleurs.onSurface,
                  ),
                  onPressed: () => setState(() => _masque = !_masque),
                )
              : null,
        ),
      ),
    );
  }
}
