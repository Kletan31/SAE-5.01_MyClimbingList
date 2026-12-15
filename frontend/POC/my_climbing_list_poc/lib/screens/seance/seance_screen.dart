import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/ligne_model.dart';
import '../../models/progression_model.dart';
import '../../models/salle_model.dart';
import '../../services/api_events.dart';
import '../../services/api_service.dart';
import '../../viewmodels/seance/seance_viewmodel.dart';
import '../../widgets/salle_image.dart';
import '../../widgets/tab_navigator.dart';
import 'favori.dart';
import 'seance_detail_screen.dart';
import 'stats_salle_screen.dart';

class SeanceScreen extends StatelessWidget {
  const SeanceScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        // context.read<ApiService>() récupère celui déclaré dans main.dart
        create: (context) => SalleViewModel(
            context.read<ApiService>(), context.read<ApiEvents>()),
        child: const _SeanceView(),
      );
}

/// Liste des salles. Si l'utilisateur a une salle favorite, son détail
/// s'ouvre directement à chaque arrivée sur l'onglet Séances.
class _SeanceView extends StatefulWidget {
  const _SeanceView();

  @override
  State<_SeanceView> createState() => _SeanceViewState();
}

class _SeanceViewState extends State<_SeanceView> {
  ValueListenable<bool>? _ongletActif;

  bool get _ongletAffiche => _ongletActif?.value ?? true;

  @override
  void initState() {
    super.initState();
    _ongletActif = TabNavigator.actifDe(context)
      ?..addListener(_surChangementOnglet);
    // Après la construction en cours : charger() notifie l'écran
    Future.microtask(_charger);
  }

  @override
  void dispose() {
    _ongletActif?.removeListener(_surChangementOnglet);
    super.dispose();
  }

  Future<void> _charger() async {
    await context.read<SalleViewModel>().charger();
    if (mounted && _ongletAffiche) _ouvrirFavori();
  }

  void _surChangementOnglet() {
    if (_ongletAffiche) _ouvrirFavori();
  }

  void _ouvrirFavori() {
    final vm = context.read<SalleViewModel>();
    final salleId = vm.salleFavoriteId;
    // Uniquement depuis la liste : on n'interrompt pas une autre page ouverte
    if (vm.chargement || salleId == null || ModalRoute.isCurrentOf(context) == false) {
      return;
    }
    Navigator.of(context).push(_RouteDetail(salleId, animee: false));
  }

  @override
  Widget build(BuildContext context) {
    // l'écran se redessine à chaque notifyListeners() du viewmodel
    final vm = context.watch<SalleViewModel>();

    return SafeArea(
      child: vm.chargement
          ? const Center(child: CircularProgressIndicator())
          : vm.erreur != null
              ? Center(child: Text('Erreur : ${vm.erreur}'))
              : ListView.separated(
                  itemCount: vm.salles.length,
                  separatorBuilder: (_, __) => const Divider(height: 20),
                  itemBuilder: (_, i) => _SalleCard(salle: vm.salles[i]),
                ),
    );
  }
}

class _SalleCard extends StatelessWidget {
  const _SalleCard({required this.salle});

  final Salle salle;

  static const double _padding = 5;
  static const double _espacement = 12;

  // paramètres de taille d'image
  static const double _imageFraction = 0.40;
  static const double _imageLargeurMin = 145;
  static const double _imageLargeurMax = 200;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => Navigator.of(context).push(_RouteDetail(salle.id)),
        child: Padding(
          padding: const EdgeInsets.all(_padding),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final imageLargeur = (constraints.maxWidth * _imageFraction)
                  .clamp(_imageLargeurMin, _imageLargeurMax)
                  .toDouble();

              // la hauteur de la carte est celle du texte, l'image s'étire à cette hauteur
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SalleImage(reference: salle.image, width: imageLargeur),
                    const SizedBox(width: _espacement),
                    Expanded(child: _Infos(salle: salle)),
                  ],
                ),
              );
            },
          ),
        ),
      );
}

// Colonne de texte d'une carte : titre, favori, stats et progressions.
class _Infos extends StatelessWidget {
  const _Infos({required this.salle});

  final Salle salle;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<SalleViewModel>();
    final favori = context
        .select<SalleViewModel, bool>((vm) => vm.estFavori(salle.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      salle.nom,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _IconeCompacte(
                    icone: favori ? Icons.star : Icons.star_border,
                    couleur: favori
                        ? Theme.of(context).colorScheme.primary
                        : null,
                    tooltip:
                        favori ? 'Retirer des favoris' : 'Mettre en favori',
                    taille: 22,
                    onPressed: () => basculerFavori(
                        context, () => vm.basculerFavori(salle.id)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _IconeCompacte(
              icone: Icons.bar_chart,
              taille: 24,
              tooltip: 'Statistiques de la salle',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => StatsSalleScreen(salle: salle),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _Progression(salleId: salle.id, type: TypeLigne.voie),
        const SizedBox(height: 10),
        _Progression(salleId: salle.id, type: TypeLigne.bloc),
      ],
    );
  }
}

class _IconeCompacte extends StatelessWidget {
  const _IconeCompacte({
    required this.icone,
    required this.taille,
    required this.onPressed,
    this.couleur,
    this.tooltip,
  });

  final IconData icone;
  final double taille;
  final VoidCallback onPressed;
  final Color? couleur;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        color: couleur,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        style: IconButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: Icon(icone, size: taille),
      );
}

/// Route vers le détail d'une salle. Sans animation d'entrée quand le détail
/// s'ouvre tout seul, pour ne pas voir la liste glisser à chaque arrivée.
class _RouteDetail extends MaterialPageRoute<void> {
  _RouteDetail(int salleId, {this.animee = true})
      : super(builder: (_) => SeanceDetailScreen(salleId: salleId));

  final bool animee;

  @override
  Duration get transitionDuration =>
      animee ? super.transitionDuration : Duration.zero;

  @override
  Duration get reverseTransitionDuration => super.transitionDuration;
}

/// Barre de progression de l'utilisateur pour un type d'ouverture d'une salle.
class _Progression extends StatelessWidget {
  const _Progression({required this.salleId, required this.type});

  final int salleId;
  final TypeLigne type;

  String _texte(Progression? progression) {
    final label = type == TypeLigne.voie ? 'Voie' : 'Bloc';
    if (progression == null) return '$label : –';
    if (progression.total == 0) return '$label : aucune ouverture';
    return '$label : ${(progression.taux * 100).round()}%';
  }

  @override
  Widget build(BuildContext context) {
    final progression = context.select<SalleViewModel, Progression?>(
        (vm) => vm.progression(salleId, type));

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_texte(progression),
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: progression?.taux ?? 0,
          minHeight: 12,
          backgroundColor: Colors.grey.shade200,
        ),
      ),
    ]);
  }
}
