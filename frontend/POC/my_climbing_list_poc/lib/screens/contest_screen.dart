import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../repositories/contest_repository.dart';
import '../services/api_events.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../viewmodels/contest_viewmodel.dart';
import '../widgets/etiquette.dart';
import 'contest/classement_screen.dart';
import 'contest/salle_contest_screen.dart';

class ContestScreen extends StatelessWidget {
  const ContestScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) => ContestViewModel(
          ContestRepository(context.read<ApiService>()),
          context.read<ApiEvents>(),
        )..charger(),
        child: const _ContestView(),
      );
}

class _ContestView extends StatelessWidget {
  const _ContestView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ContestViewModel>();
    if (vm.chargement) return const Center(child: CircularProgressIndicator());
    if (vm.erreur != null) return Center(child: Text('Erreur : ${vm.erreur}'));

    final salles = vm.salles;
    return CustomScrollView(slivers: [
      SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverToBoxAdapter(
          child: _Tuile(
            icone: LucideIcons.trophy,
            titre: 'Alti Ligue',
            badge: const Etiquette(
                texte: 'Classement global', couleur: Colors.purple),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ClassementScreen()),
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            mainAxisExtent: 170,
          ),
          itemCount: salles.length,
          itemBuilder: (_, i) {
            final salle = salles[i];
            final nb = vm.nbEnCours(salle.id);
            return _Tuile(
              icone: LucideIcons.swords,
              titre: salle.nom,
              badge: Etiquette(
                texte: nb == 0 ? 'Aucun en cours' : '$nb en cours',
                couleur: nb == 0 ? Colors.grey : Colors.purple,
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => SalleContestScreen(salle: salle)),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

class _Tuile extends StatelessWidget {
  const _Tuile({
    required this.icone,
    required this.titre,
    required this.badge,
    required this.onTap,
  });

  final IconData icone;
  final String titre;
  final Widget badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.pageAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icone, color: AppTheme.pageAccent, size: 28),
              ),
              const SizedBox(height: 12),
              Text(titre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              badge,
            ]),
          ),
        ),
      );
}
