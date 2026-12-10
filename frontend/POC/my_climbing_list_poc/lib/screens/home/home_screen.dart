import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_events.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../viewmodels/home/home_viewmodel.dart';
import '../../widgets/chiffre.dart';
import '../../widgets/etiquette.dart';
import '../../widgets/grade_badge.dart';
import 'session_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) => HomeViewModel(
          context.read<ApiService>(),
          context.read<ApiEvents>(),
        )..charger(),
        child: const _HomeView(),
      );
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final nb = vm.sessions.length;

    return SafeArea(
      child: vm.chargement
          ? const Center(child: CircularProgressIndicator())
          : vm.erreur != null
              ? Center(child: Text('Erreur : ${vm.erreur}'))
              : Column(children: [
                  _ApercuSemaine(
                    seances: vm.nbSessionsSemaine,
                    montees: vm.monteesSemaine,
                    tops: vm.topsSemaine,
                    max: vm.maxSemaine,
                  ),
                  const Divider(height: 1, thickness: 1),
                  Expanded(
                    child: vm.sessions.isEmpty
                        ? const Center(child: Text('Aucune séance'))
                        : ListView.separated(
                            itemCount: vm.sessions.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) =>
                                _SessionTile(session: vm.sessions[i]),
                          ),
                  ),
                  const Divider(height: 1, thickness: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      '$nb ${pluriel(nb, 'séance')} ${pluriel(nb, 'enregistrée')}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ]),
    );
  }
}

class _ApercuSemaine extends StatelessWidget {
  final int seances, montees, tops;
  final String? max;
  const _ApercuSemaine({
    required this.seances,
    required this.montees,
    required this.tops,
    required this.max,
  });

  @override
  Widget build(BuildContext context) => Column(children: [
        const Etiquette(
            texte: 'Aperçu de la semaine', couleur: AppTheme.fondEtiquette),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            Chiffre(valeur: '$seances', label: pluriel(seances, 'Séance')),
            Chiffre(valeur: '$montees', label: pluriel(montees, 'Montée')),
            const SizedBox(height: 32, child: VerticalDivider(width: 1)),
            Chiffre(valeur: '$tops', label: 'Top'),
            Chiffre(valeur: max ?? '-', label: 'Max'),
          ]),
        ),
      ]);
}

class _SessionTile extends StatelessWidget {
  final Session session;
  const _SessionTile({required this.session});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SessionDetailScreen(session: session),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Flexible(
                        child: Text(session.nom,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(session.typeLabel,
                            style: const TextStyle(
                                fontSize: 9, color: Colors.black87)),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Text(formatDateLongue(session.date),
                        style: const TextStyle(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w600)),
                  ]),
            ),
            Chiffre(
                valeur: '${session.montees}',
                label: pluriel(session.montees, 'Montée')),
            const SizedBox(height: 40, child: VerticalDivider(width: 24)),
            Chiffre(valeur: '${session.tops}', label: 'Top'),
            const SizedBox(width: 20),
            GradeBadge(cotation: session.max, label: 'Max'),
          ]),
        ),
      );
}
