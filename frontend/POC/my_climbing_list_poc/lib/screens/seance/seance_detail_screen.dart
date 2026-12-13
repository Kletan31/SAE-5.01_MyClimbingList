import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/screens/seance/ajout_seance_screen.dart';
import 'package:my_climbing_list_poc/screens/seance/favori.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';
import 'package:my_climbing_list_poc/theme/app_theme.dart';
import 'package:my_climbing_list_poc/viewmodels/seance/seance_detail_viewmodel.dart';
import 'package:my_climbing_list_poc/widgets/app_header.dart';
import 'package:my_climbing_list_poc/widgets/carte_salle.dart';
import 'package:my_climbing_list_poc/widgets/ligne_table.dart';
import 'package:my_climbing_list_poc/widgets/selection_voie_bloc.dart';
import 'package:provider/provider.dart';

class SeanceDetailScreen extends StatelessWidget {
  final int salleId;
  const SeanceDetailScreen({super.key, required this.salleId});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) =>
            SeanceDetailViewModel(context.read<ApiService>(), salleId)
              ..charger(),
        child: const _SeanceDetailView(),
      );
}

class _SeanceDetailView extends StatelessWidget {
  const _SeanceDetailView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SeanceDetailViewModel>();

    final title = vm.chargement
        ? 'Chargement...'
        : vm.erreur != null
            ? 'Erreur'
            : vm.salle?.nom ?? 'Salle inconnue';

    return Scaffold(
      appBar: AppHeader(title: title, retour: 'Liste'),
      body: vm.chargement
          ? const Center(child: CircularProgressIndicator())
          : vm.erreur != null
              ? Center(child: Text('Erreur : ${vm.erreur}'))
              : vm.salle == null
                  ? const Center(child: Text('Salle introuvable'))
                  : Column(children: [
                      const _BandeauSuperieur(),
                      Expanded(
                        // carte mock ou liste selon le bouton du bandeau
                        child:
                            vm.vueCarte ? const _VueCarte() : const _VueListe(),
                      ),
                    ]),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: vm.aSelection // null = pas de bouton
          ? FloatingActionButton.extended(
              heroTag: null, // évite un conflit d'animation entre pages
              icon: const Icon(Icons.add),
              label: Text('Ajouter ma séance (${vm.nbSelection})'),
              backgroundColor: AppTheme.pageAccent,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      AjoutSeanceScreen(lignes: vm.lignesSelectionnees),
                ),
              ),
            )
          : null,
    );
  }
}

class _BandeauSuperieur extends StatelessWidget {
  const _BandeauSuperieur();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SeanceDetailViewModel>();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Row(children: [
        IconButton(
          onPressed: () => basculerFavori(context, vm.basculerFavori),
          tooltip: vm.favori ? 'Retirer des favoris' : 'Mettre en favori',
          color: vm.favori ? Theme.of(context).colorScheme.primary : null,
          icon: Icon(vm.favori ? Icons.star : Icons.star_border),
        ),
        Expanded(
          child: Center(
            child: SelectionVoieBloc(
              selected: vm.type,
              onChanged: vm.changerType,
            ),
          ),
        ),
        IconButton(
          onPressed: vm.basculerVue,
          icon: Icon(vm.vueCarte ? Icons.list : Icons.map_outlined),
        ),
      ]),
    );
  }
}

// Plan 2D (60 %) au-dessus des ouvertures de la zone sélectionnée (40 %)
class _VueCarte extends StatelessWidget {
  const _VueCarte();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SeanceDetailViewModel>();

    final lignes = vm.plan != null && vm.zoneActive == null
        ? const _Message(
            icone: Icons.touch_app_outlined,
            texte: 'Aucune ouverture placée sur le plan pour ce type.',
          )
        : LigneTable(
            // nouvelle clé par zone : la liste repart du début
            key: ValueKey('lignes-${vm.type.name}-${vm.zoneActive}'),
            lignes: vm.lignesDeLaZone,
            afficherRelais: vm.plan == null,
            libelleRelais: _libelleRelais(vm.type),
            estSelectionnee: vm.estSelectionnee,
            onSelect: vm.basculerSelection,
            affichageCase: vm.caseCochee,
          );

    return LayoutBuilder(builder: (context, c) {
      // Paysage : plan à gauche, liste à droite (sinon le plan serait trop bas)
      if (c.maxWidth > c.maxHeight * 1.3) {
        return Row(children: [
          const Expanded(flex: 3, child: _Plan()),
          const VerticalDivider(width: 1),
          Expanded(
            flex: 2,
            child: Column(children: [
              const _EnteteZone(),
              Expanded(child: lignes),
            ]),
          ),
        ]);
      }
      return Column(children: [
        const Expanded(flex: 3, child: _Plan()),
        const _EnteteZone(),
        Expanded(flex: 2, child: lignes),
      ]);
    });
  }
}

String _libelleRelais(TypeLigne type) =>
    type == TypeLigne.voie ? 'Relais' : 'Secteur';

class _Plan extends StatelessWidget {
  const _Plan();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SeanceDetailViewModel>();
    final plan = vm.plan;

    if (vm.erreurPlan != null) {
      return _Message(
        icone: Icons.error_outline,
        texte: 'Impossible d\'afficher le plan de la salle.',
        detail: vm.erreurPlan,
      );
    }
    if (plan == null) {
      return const _Message(
        icone: Icons.map_outlined,
        texte: 'Pas de plan disponible pour cette salle.',
      );
    }
    return CarteSalle(
      key: ValueKey('plan-${vm.salleId}'),
      plan: plan,
      zones: vm.zonesVisibles,
      zoneActive: vm.zoneActive,
      onZoneChoisie: vm.choisirZone,
    );
  }
}

// Zone sélectionnée + avertissement pour les ouvertures non placées
class _EnteteZone extends StatelessWidget {
  const _EnteteZone();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SeanceDetailViewModel>();
    final zone = vm.zoneActive == null ? null : vm.plan?.zone(vm.zoneActive!);
    final horsPlan = vm.plan == null ? 0 : vm.lignesHorsPlan.length;
    if (zone == null && horsPlan == 0) return const SizedBox.shrink();

    final n = vm.lignesDeLaZone.length;
    final nom = vm.type == TypeLigne.voie ? 'voie' : 'bloc';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(children: [
        if (zone != null)
          Expanded(
            child: Semantics(
              liveRegion: true, // annonce la sélection au lecteur d'écran
              child: Text(
                '${zone.libelle} · $n $nom${n > 1 ? 's' : ''}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          )
        else
          const Spacer(),
        if (horsPlan > 0)
          Tooltip(
            triggerMode: TooltipTriggerMode.tap,
            message:
                '$horsPlan ouverture(s) sans ${_libelleRelais(vm.type).toLowerCase()} '
                'connu sur le plan : visibles dans la vue liste.',
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.warning_amber,
                  size: 18, color: Colors.orange.shade800),
              const SizedBox(width: 4),
              Text('$horsPlan hors plan',
                  style:
                      TextStyle(fontSize: 12, color: Colors.orange.shade800)),
            ]),
          ),
      ]),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icone;
  final String texte;
  final String? detail;

  const _Message({required this.icone, required this.texte, this.detail});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icone, size: 40, color: Theme.of(context).hintColor),
            const SizedBox(height: 8),
            Text(texte, textAlign: TextAlign.center),
            if (detail != null) ...[
              const SizedBox(height: 4),
              Text(detail!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12, color: Theme.of(context).hintColor)),
            ],
          ]),
        ),
      );
}

class _VueListe extends StatelessWidget {
  const _VueListe();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SeanceDetailViewModel>();

    return LigneTable(
      lignes: vm.lignesFiltrees,
      afficherRelais: true,
      libelleRelais: _libelleRelais(vm.type),
      estSelectionnee: vm.estSelectionnee,
      onSelect: vm.basculerSelection,
      affichageCase: vm.caseCochee,
    );
  }
}
