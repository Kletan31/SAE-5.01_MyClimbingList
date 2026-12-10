import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/contest_model.dart';
import '../../models/ligne_model.dart';
import '../../models/salle_model.dart';
import '../../repositories/contest_repository.dart';
import '../../services/api_events.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/contest_viewmodel.dart';
import '../../widgets/app_header.dart';
import '../../widgets/etiquette.dart';
import 'contest_detail_screen.dart';
import '../../utils/format.dart';

class SalleContestScreen extends StatelessWidget {
  const SalleContestScreen({super.key, required this.salle});

  final Salle salle;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) => ContestViewModel(
          ContestRepository(context.read<ApiService>()),
          context.read<ApiEvents>(),
        )..charger(),
        child: Scaffold(
          appBar: AppHeader(title: salle.nom, retour: true),
          body: _SalleView(salle: salle),
        ),
      );
}

class _SalleView extends StatelessWidget {
  const _SalleView({required this.salle});

  final Salle salle;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ContestViewModel>();
    if (vm.chargement) return const Center(child: CircularProgressIndicator());
    if (vm.erreur != null) return Center(child: Text('Erreur : ${vm.erreur}'));

    final contests = vm.contestsDe(salle.id);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SegmentedButton<OngletContest>(
          showSelectedIcon: false,
          expandedInsets: EdgeInsets.zero,
          segments: const [
            ButtonSegment(
                value: OngletContest.permanent, label: Text('Permanent')),
            ButtonSegment(
                value: OngletContest.evenement, label: Text('Événement')),
            ButtonSegment(
                value: OngletContest.resultats, label: Text('Résultats')),
          ],
          selected: {vm.onglet},
          onSelectionChanged: (s) => vm.changerOnglet(s.first),
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: AppTheme.accent,
            selectedForegroundColor: Colors.white,
            side: const BorderSide(color: AppTheme.accent),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ),
      const Divider(height: 1),
      Expanded(
        child: contests.isEmpty
            ? const Center(child: Text('Aucun contest'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: contests.length,
                itemBuilder: (_, i) =>
                    _CarteContest(contest: contests[i], salle: salle),
              ),
      ),
    ]);
  }
}

class _CarteContest extends StatelessWidget {
  const _CarteContest({required this.contest, required this.salle});

  final Contest contest;
  final Salle salle;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Text(contest.nom,
                  style: Theme.of(context).textTheme.titleLarge),
            ),
            // Mêmes couleurs que les tags du reste de l'app
            Etiquette(
              texte: contest.type == TypeLigne.voie ? 'Voie' : 'Bloc',
              couleur: AppTheme.couleurTag(contest.type.name),
            ),
          ]),
          Text(contest.description ?? 'Aucune description.',
              style: const TextStyle(fontStyle: FontStyle.italic)),
          if (!contest.permanent) ...[
            const SizedBox(height: 6),
            Text(
                'Du ${formatDate(contest.dateDebut ?? contest.dateFin!)} '
                'au ${formatDate(contest.dateFin!)}',
                style: const TextStyle(color: Colors.grey)),
          ],
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    ContestDetailScreen(contest: contest, salle: salle),
              ),
            ),
            child: const Text('Voir'),
          ),
        ]),
      ),
    );
  }
}
