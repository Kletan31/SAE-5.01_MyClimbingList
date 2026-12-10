import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/contest_model.dart';
import '../../models/ligne_model.dart';
import '../../models/salle_model.dart';
import '../../repositories/contest_repository.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_header.dart';
import '../../widgets/grade_badge.dart';

// Provisoire (pas de maquette) : liste des lignes du contest
class ContestDetailScreen extends StatefulWidget {
  const ContestDetailScreen(
      {super.key, required this.contest, required this.salle});

  final Contest contest;
  final Salle salle;

  @override
  State<ContestDetailScreen> createState() => _ContestDetailScreenState();
}

class _ContestDetailScreenState extends State<ContestDetailScreen> {
  late final Future<List<Ligne>> _lignes =
      ContestRepository(context.read<ApiService>())
          .lignes(widget.contest, widget.salle.id);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppHeader(title: widget.salle.nom, retour: true),
        body: FutureBuilder<List<Ligne>>(
          future: _lignes,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text('Erreur : ${snapshot.error}'));
            }
            final lignes = snapshot.data;
            if (lignes == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView(padding: const EdgeInsets.all(16), children: [
              Text(widget.contest.nom,
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              if (lignes.isEmpty) const Text('Aucune ligne pour ce contest.'),
              for (final l in lignes)
                Card(
                  child: ListTile(
                    leading: GradeBadge(cotation: l.cotation),
                    title: Text(l.secteur ?? 'Ligne ${l.id}'),
                    subtitle: Text(l.proprietes.join(', ')),
                    trailing: Icon(Icons.circle,
                        color: AppTheme.couleurLigne(l.couleur)),
                  ),
                ),
            ]);
          },
        ),
      );
}
