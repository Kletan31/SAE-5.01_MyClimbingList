import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../models/classement_model.dart';
import '../../repositories/contest_repository.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/contest_viewmodel.dart';
import '../../widgets/app_header.dart';
import '../../widgets/etiquette.dart';
import '../../widgets/grade_badge.dart';
import '../../widgets/selection_voie_bloc.dart';
import '../../utils/format.dart';

class ClassementScreen extends StatelessWidget {
  const ClassementScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) => ClassementViewModel(
          ContestRepository(context.read<ApiService>()),
        )..charger(),
        child: const Scaffold(
          appBar: AppHeader(title: 'Alti Ligue', retour: true),
          body: _ClassementView(),
        ),
      );
}

class _ClassementView extends StatelessWidget {
  const _ClassementView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ClassementViewModel>();

    return ListView(padding: const EdgeInsets.all(16), children: [
      const Icon(LucideIcons.trophy, size: 48, color: AppTheme.pageAccent),
      const SizedBox(height: 12),
      if (vm.classement.isNotEmpty)
        Text('Classement du jour • ${formatDate(vm.classement.first.date)}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey)),
      const SizedBox(height: 16),
      Center(
        child: SelectionVoieBloc(selected: vm.type, onChanged: vm.changerType),
      ),
      const SizedBox(height: 16),
      if (vm.chargement)
        const Center(child: CircularProgressIndicator())
      else if (vm.erreur != null)
        Center(child: Text('Erreur : ${vm.erreur}'))
      else
        for (final c in vm.classement)
          _CarteRang(classement: c, salle: vm.nomsSalles[c.idSalle] ?? ''),
    ]);
  }
}

class _CarteRang extends StatelessWidget {
  const _CarteRang({required this.classement, required this.salle});

  final Classement classement;
  final String salle;

  @override
  Widget build(BuildContext context) {
    final c = classement;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Row(children: [
            Text('#${c.rang}  ', style: const TextStyle(fontSize: 16)),
            Expanded(
              child: Text(c.pseudo,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            Etiquette(
                texte: c.cotationMax,
                couleur: GradeBadge.couleurPour(c.cotationMax)),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            Text('Score ${c.score}',
                style: const TextStyle(color: Colors.grey)),
            if (c.enProgression)
              const Icon(Icons.arrow_drop_up, color: Colors.green),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text.rich(TextSpan(children: [
              const TextSpan(
                  text: 'Top', style: TextStyle(fontWeight: FontWeight.bold)),
              TextSpan(text: ' : ${c.top}'),
            ])),
            Text(salle, style: const TextStyle(color: Colors.grey)),
          ]),
        ]),
      ),
    );
  }
}
