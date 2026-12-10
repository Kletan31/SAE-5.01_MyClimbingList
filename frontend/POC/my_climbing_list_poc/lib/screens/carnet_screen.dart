import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';
import 'package:my_climbing_list_poc/theme/app_theme.dart';
import 'package:my_climbing_list_poc/utils/format.dart';
import 'package:my_climbing_list_poc/viewmodels/carnet_viewmodel.dart';
import 'package:my_climbing_list_poc/widgets/app_header.dart';
import 'package:my_climbing_list_poc/widgets/carnet_ligne.dart';
import 'package:provider/provider.dart';

class CarnetScreen extends StatelessWidget {
  const CarnetScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const AppHeader(title: 'Carnet', retour: true),
        body: ChangeNotifierProvider(
          create: (context) => CarnetViewModel(
            context.read<ApiService>(),
            context.read<ApiEvents>(),
          )..charger(),
          child: const _CarnetBody(),
        ),
      );
}

class _CarnetBody extends StatelessWidget {
  const _CarnetBody();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CarnetViewModel>();
    if (vm.chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.erreur != null) {
      return Center(child: Text('Erreur : ${vm.erreur}'));
    }

    return SafeArea(
      child: Column(
        children: [
          _Filtres(vm: vm),
          Expanded(
            child: vm.items.isEmpty
                ? const Center(child: Text('Aucune ascension pour ce filtre.'))
                : ListView.separated(
                    itemCount: vm.items.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: AppTheme.separateur),
                    itemBuilder: (_, index) {
                      final item = vm.items[index];
                      return CarnetLigneTile(
                        ligne: item.ligne,
                        grimpe: item.grimpe,
                        date: item.date,
                        salle: item.salle,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _Filtres extends StatelessWidget {
  final CarnetViewModel vm;
  const _Filtres({required this.vm});

  @override
  Widget build(BuildContext context) {
    final nb = vm.items.length;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 14),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _FilterButton(
                icon: LucideIcons.zap,
                color: AppTheme.couleurFlash,
                selected: vm.flashActif,
                onPressed: vm.changerFlash,
              ),
              const SizedBox(width: 48),
              _FilterButton(
                icon: LucideIcons.arrowUp,
                color: AppTheme.couleurTop,
                selected: vm.topActif,
                onPressed: vm.changerTop,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '$nb ${pluriel(nb, 'ascension')} ${pluriel(nb, 'réalisée')}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onPressed;

  const _FilterButton({
    required this.icon,
    required this.color,
    required this.selected,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? color : const Color(0xFF292D2F),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
      );
}
