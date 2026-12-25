import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/models/stats_salle_model.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';
import 'package:my_climbing_list_poc/theme/app_theme.dart';
import 'package:my_climbing_list_poc/viewmodels/seance/stats_salle_viewmodel.dart';
import 'package:my_climbing_list_poc/widgets/app_header.dart';
import 'package:my_climbing_list_poc/widgets/graphe_cotations.dart';
import 'package:my_climbing_list_poc/widgets/selection_voie_bloc.dart';
import 'package:my_climbing_list_poc/widgets/tags_ouverture.dart';
import 'package:provider/provider.dart';

/// Répartition des ouvertures d'une salle par cotation, style et propriété.
class StatsSalleScreen extends StatelessWidget {
  const StatsSalleScreen({super.key, required this.salle});

  final Salle salle;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) =>
            StatsSalleViewModel(context.read<ApiService>(), salle.id)
              ..charger(),
        child: Scaffold(
          appBar: AppHeader(title: salle.nom, retour: 'Liste'),
          body: const SafeArea(child: _StatsView()),
        ),
      );
}

class _StatsView extends StatelessWidget {
  const _StatsView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<StatsSalleViewModel>();
    if (vm.chargement) return const Center(child: CircularProgressIndicator());
    if (vm.erreur != null) return Center(child: Text('Erreur : ${vm.erreur}'));

    final couleurStyle = Theme.of(context).brightness == Brightness.dark
        ? '#757575'
        : '#323232';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      child: Column(children: [
        SelectionVoieBloc(selected: vm.type, onChanged: vm.changerType),
        const SizedBox(height: 24),
        GrapheCotations(cotations: vm.cotations),
        const SizedBox(height: 20),
        _Compteurs(vm: vm),
        const SizedBox(height: 28),
        _Filtres(
          repartitions: vm.styles,
          actifs: vm.stylesActifs,
          couleurParDefaut: couleurStyle,
          styleTexte: const TextStyle(fontWeight: FontWeight.bold),
          onTap: vm.basculerStyle,
        ),
        const SizedBox(height: 20),
        _Filtres(
          repartitions: vm.proprietes,
          actifs: vm.proprietesActives,
          couleurParDefaut: couleurStyle,
          styleTexte: const TextStyle(fontStyle: FontStyle.italic),
          onTap: vm.basculerPropriete,
        ),
        const SizedBox(height: 28),
        Text(
          vm.total > 1
              ? '${vm.total} ouvertures disponibles'
              : '${vm.total} ouverture disponible',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ]),
    );
  }
}

class _Compteurs extends StatelessWidget {
  const _Compteurs({required this.vm});

  final StatsSalleViewModel vm;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 64,
        children: vm.type == TypeLigne.bloc
            ? [_compteur(vm.total, 'Bloc', AppTheme.pageAccent)]
            : [
                _compteur(vm.moulinette, 'Moulinette', AppTheme.pageAccent),
                _compteur(vm.enTete, 'Tête', AppTheme.tete),
              ],
      );

  Widget _compteur(int valeur, String label, Color couleur) =>
      Column(spacing: 4, children: [
        TagOuverture(
          // Espaces insécables : Flutter ignore une espace simple en fin de texte
          valeur: '\u00A0$valeur\u00A0',
          couleur: '#${couleur.toARGB32().toRadixString(16)}',
          tailleTexte: 24,
          styleTexte: const TextStyle(fontWeight: FontWeight.bold),
        ),
        Text(label),
      ]);
}

/// Rangée de filtres cumulables : toucher un tag le coche ou le décoche.
class _Filtres extends StatelessWidget {
  const _Filtres({
    required this.repartitions,
    required this.actifs,
    required this.couleurParDefaut,
    required this.styleTexte,
    required this.onTap,
  });

  final List<Repartition> repartitions;
  final Set<String> actifs;
  final String couleurParDefaut;
  final TextStyle styleTexte;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final r in repartitions)
            Flexible(
              child: Semantics(
                button: true,
                selected: actifs.contains(r.nom),
                child: InkWell(
                  onTap: () => onTap(r.nom),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    child: Column(spacing: 4, children: [
                      SizedBox(
                        width: 80,
                        child: TagOuverture(
                          valeur: r.nom,
                          couleur: r.couleurHex ?? couleurParDefaut,
                          tailleTexte: 13,
                          styleTexte: styleTexte,
                          fond: actifs.contains(r.nom),
                        ),
                      ),
                      Text('${r.pourcentage}% | ${r.nombre}',
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.bold)),
                    ]),
                  ),
                ),
              ),
            ),
        ],
      );
}
