import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/contest_model.dart';
import '../../models/ligne_model.dart';
import '../../models/salle_model.dart';
import '../../repositories/contest_repository.dart';
import '../../services/api_events.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../viewmodels/contest_detail_viewmodel.dart';
import '../../widgets/app_header.dart';
import '../../widgets/etiquette.dart';

// Un contest dans une salle, comme contest_detail_view de l'app web :
// - terminé, ou en cours et inscrit : classement et topo
// - sinon : présentation + inscription
class ContestDetailScreen extends StatelessWidget {
  const ContestDetailScreen(
      {super.key, required this.contest, required this.salle});

  final Contest contest;
  final Salle salle;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) => ContestDetailViewModel(
          ContestRepository(context.read<ApiService>()),
          context.read<ApiEvents>(),
          contest: contest,
          salle: salle,
        )..charger(),
        child: const Scaffold(
          appBar: AppHeader(title: 'Contests', retour: true),
          body: _ContestDetailView(),
        ),
      );
}

class _ContestDetailView extends StatelessWidget {
  const _ContestDetailView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ContestDetailViewModel>();
    if (vm.chargement) return const Center(child: CircularProgressIndicator());
    if (vm.erreur != null) return Center(child: Text('Erreur : ${vm.erreur}'));
    return vm.afficheResultats ? const _Resultats() : const _Presentation();
  }
}

// ---------------------------------------------------------------------------
// Présentation et inscription
// ---------------------------------------------------------------------------

class _Presentation extends StatelessWidget {
  const _Presentation();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ContestDetailViewModel>();
    final c = vm.contest;
    final gris = Theme.of(context).colorScheme.onSurfaceVariant;

    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Text(c.nom,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w600)),
        ),
        Etiquette(texte: '${vm.nbParticipants}', couleur: Colors.grey.shade600),
      ]),
      const SizedBox(height: 8),
      Padding(
        padding: const EdgeInsets.only(left: 10),
        child: Text(
          c.permanent
              ? _descriptionPermanent(c)
              : c.description ?? 'Aucune description',
          textAlign: TextAlign.justify,
          style:
              TextStyle(fontStyle: FontStyle.italic, color: gris, height: 1.4),
        ),
      ),
      const SizedBox(height: 12),
      _Info('Discipline', c.type == TypeLigne.voie ? 'Voie' : 'Bloc'),
      const _Info('Format', '$pointsParLigne points'),
      if (!c.permanent)
        _Info('Dates',
            'du ${formatDate(c.dateDebut ?? c.dateFin!)} au ${formatDate(c.dateFin!)}'),
      const SizedBox(height: 20),
      if (vm.inscrit) ..._inscrit(context, vm) else ..._nonInscrit(vm, gris),
    ]);
  }

  // Mêmes messages que l'app web (contest_detail.html)
  List<Widget> _inscrit(BuildContext context, ContestDetailViewModel vm) => [
        if (vm.enAttente)
          const _Alerte(
              'Votre inscription est en attente de validation par un membre du staff.',
              Colors.blue),
        if (vm.refuse)
          const _Alerte(
              'Votre inscription a été refusée par un membre du staff.',
              Colors.red),
        if (!vm.aCommence && vm.acces)
          _Alerte(
              'Votre inscription est validée !\n'
              'Le contest débute le ${formatDate(vm.contest.dateDebut!)}.\n'
              'Vous pourrez accéder au topo à partir de cette date.',
              Colors.orange),
        Center(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.pageAccent,
              side: const BorderSide(color: AppTheme.pageAccent),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: vm.charger,
            child: const Text('Actualiser'),
          ),
        ),
      ];

  List<Widget> _nonInscrit(ContestDetailViewModel vm, Color gris) => [
        Center(
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.pageAccent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              textStyle:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: vm.envoi ? null : vm.participer,
            child: const Text('Participer'),
          ),
        ),
        if (vm.contest.payant || !vm.aCommence) ...[
          const SizedBox(height: 8),
          Text(
            vm.contest.payant
                ? 'Votre inscription passera en attente de validation par le staff.'
                : 'Le contest débute le ${formatDate(vm.contest.dateDebut!)}.',
            textAlign: TextAlign.center,
            style: TextStyle(color: gris),
          ),
        ],
      ];
}

class _Alerte extends StatelessWidget {
  const _Alerte(this.texte, this.couleur);

  final String texte;
  final Color couleur;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: couleur.withValues(alpha: 0.12),
          border: Border.all(color: couleur.withValues(alpha: 0.4)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(texte,
            textAlign: TextAlign.center, style: const TextStyle(height: 1.5)),
      );
}

class _Info extends StatelessWidget {
  const _Info(this.libelle, this.valeur);

  final String libelle, valeur;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child:
            Text.rich(TextSpan(style: const TextStyle(fontSize: 16), children: [
          TextSpan(
              text: '$libelle : ',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          TextSpan(text: valeur),
        ])),
      );
}

// Texte commun à tous les contests permanents
String _descriptionPermanent(Contest c) {
  final voie = c.type == TypeLigne.voie;
  final degre = c.cotationMin!.substring(0, 1);
  final lignes = voie ? 'voies' : 'blocs';
  final uneLigne = voie ? 'une voie' : 'un bloc';
  final actives = voie ? 'voies actives' : 'blocs actifs';
  final renouvellement = voie
      ? 'de nouvelles voies sont ajoutées et d\'anciennes retirées'
      : 'de nouveaux blocs sont ajoutés et d\'anciens retirés';

  return 'Participez au contest permanent dédié aux $lignes du ${degre}e degré '
      '(${c.cotationMin} à ${c.cotationMax}).\n\n'
      '🎯 Objectif — Vous permettre de progresser par paliers en vous '
      'concentrant sur une famille de cotations homogènes. Idéal pour mesurer '
      'vos progrès au fil des séances.\n\n'
      '🧭 Fonctionnement\n'
      '- Parcourez la liste des $actives dans votre salle et choisissez '
      '$uneLigne du ${degre}e degré.\n'
      '- Enregistrez vos essais et vos réussites directement depuis '
      'l\'application.\n'
      '- Le classement se met à jour automatiquement : plus vous réussissez, '
      'plus vous grimpez !\n\n'
      '💡 Conseils\n'
      '- Variez les styles pour une progression complète.\n'
      '- Revenez sur vos projets : transformer un essai en réussite est ce '
      'qui fait le plus progresser.\n\n'
      'ℹ️ Remarques\n'
      '- Ce contest est permanent : commencez et revenez quand vous voulez.\n'
      '- Les ouvertures peuvent évoluer : $renouvellement selon la vie de la '
      'salle.';
}

// ---------------------------------------------------------------------------
// Classement et topo
// ---------------------------------------------------------------------------

class _Resultats extends StatelessWidget {
  const _Resultats();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ContestDetailViewModel>();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: _Onglets<OngletResultat>(
            couleur: AppTheme.accent,
            valeur: vm.onglet,
            onChanged: vm.changerOnglet,
            libelles: const {
              OngletResultat.classement: 'Classement',
              OngletResultat.topo: 'Topo',
            },
          ),
        ),
        const SizedBox(height: 12),
        if (vm.onglet == OngletResultat.classement) ...[
          _Onglets<FiltreGenre>(
            couleur: Colors.purple,
            valeur: vm.filtre,
            onChanged: vm.changerFiltre,
            libelles: const {
              FiltreGenre.general: 'Général',
              FiltreGenre.femmes: 'Femmes',
              FiltreGenre.hommes: 'Hommes',
            },
          ),
          const SizedBox(height: 8),
          const Expanded(child: _Cadre(child: _Classement())),
        ] else
          const Expanded(child: _Cadre(child: _Topo())),
      ]),
    );
  }
}

class _Classement extends StatelessWidget {
  const _Classement();

  @override
  Widget build(BuildContext context) {
    final rangs = context.watch<ContestDetailViewModel>().classement;
    if (rangs.isEmpty) return const Center(child: Text('Aucun participant'));

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: rangs.length,
      itemBuilder: (_, i) {
        final r = rangs[i];
        return ListTile(
          dense: true,
          title: Text.rich(
              TextSpan(style: const TextStyle(fontSize: 16), children: [
            TextSpan(
                text: '${r.rang}. ',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            TextSpan(text: r.pseudo),
          ])),
          trailing: Etiquette(texte: '${r.score}', couleur: Colors.blue),
        );
      },
    );
  }
}

class _Topo extends StatelessWidget {
  const _Topo();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ContestDetailViewModel>();
    if (vm.lignes.isEmpty) {
      return const Center(child: Text('Aucune ligne pour ce contest'));
    }

    return ListView.separated(
      itemCount: vm.lignes.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final l = vm.lignes[i];
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${l.secteur ?? 'Ligne ${l.id}'} • ${l.couleur}',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      Text('${l.cotation} – ${l.couleur}'),
                    ]),
              ),
              Etiquette(
                  texte: '${vm.pointsLigne(l)} pts',
                  couleur: Colors.grey.shade600),
            ]),
            Checkbox(
              value: vm.aTop(l),
              onChanged: vm.peutCocher ? (_) => vm.basculerTop(l) : null,
              visualDensity: VisualDensity.compact,
            ),
            const Text('Top'),
          ]),
        );
      },
    );
  }
}

// Bordure grise autour des listes
class _Cadre extends StatelessWidget {
  const _Cadre({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300, width: 2),
          borderRadius: BorderRadius.circular(6),
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      );
}

class _Onglets<T> extends StatelessWidget {
  const _Onglets({
    required this.couleur,
    required this.valeur,
    required this.onChanged,
    required this.libelles,
  });

  final Color couleur;
  final T valeur;
  final ValueChanged<T> onChanged;
  final Map<T, String> libelles;

  @override
  Widget build(BuildContext context) => SegmentedButton<T>(
        showSelectedIcon: false,
        expandedInsets: EdgeInsets.zero,
        segments: [
          for (final e in libelles.entries)
            ButtonSegment(value: e.key, label: Text(e.value)),
        ],
        selected: {valeur},
        onSelectionChanged: (s) => onChanged(s.first),
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: couleur,
          selectedForegroundColor: Colors.white,
          side: BorderSide(color: couleur),
          visualDensity: VisualDensity.compact,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      );
}
