import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:my_climbing_list_poc/models/langue.dart';

class SelecteurLangue extends StatelessWidget {
  final ValueChanged<Langue> onChanged;

  const SelecteurLangue({super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130,
      child: DropdownButtonFormField<Langue>(
        initialValue: Langue.fr,
        isExpanded: true,
        icon: const Icon(LucideIcons.chevronDown, size: 16),
        style: Theme.of(context).textTheme.bodyMedium,
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.7),
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide.none,
          ),
        ),
        items: [
          for (final langue in Langue.values)
            DropdownMenuItem(
              value: langue,
              child: Center(child: Text(langue.libelle)),
            ),
        ],
        onChanged: (langue) {
          if (langue != null) onChanged(langue);
        },
      ),
    );
  }
}
