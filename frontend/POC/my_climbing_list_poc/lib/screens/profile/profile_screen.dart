import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/controllers/auth/session_controller.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/screens/account_screen.dart';
import 'package:my_climbing_list_poc/screens/carnet_screen.dart';
import 'package:my_climbing_list_poc/screens/retour_screen.dart';
import 'package:my_climbing_list_poc/screens/suivi_screen.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';
import 'package:my_climbing_list_poc/theme/app_theme.dart';
import 'package:my_climbing_list_poc/viewmodels/profile/profile_viewmodel.dart';
import 'package:my_climbing_list_poc/widgets/app_header.dart';
import 'package:my_climbing_list_poc/widgets/chiffre.dart';
import 'package:my_climbing_list_poc/widgets/etiquette.dart';
import 'package:my_climbing_list_poc/widgets/grade_badge.dart';
import 'package:my_climbing_list_poc/widgets/selection_voie_bloc.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) => AccountViewModel(
          context.read<ApiService>(),
          context.read<ApiEvents>(),
        )..charger(),
        child: const _AccountView(),
      );
}

class _AccountView extends StatelessWidget {
  const _AccountView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AccountViewModel>();

    return Scaffold(
      appBar: const AppHeader(title: 'Profil'),
      body: vm.chargement
          ? const Center(child: CircularProgressIndicator())
          : vm.erreur != null
              ? Center(child: Text('Erreur : ${vm.erreur}'))
              : vm.user == null
                  ? const Center(child: Text('Utilisateur introuvable'))
                  : ListView(children: [
                      const _BarreActions(),
                      _Identite(nom: vm.nomUtilisateur),
                      const SizedBox(height: 16),
                      Center(
                        child: SelectionVoieBloc(
                            selected: vm.type, onChanged: vm.changerType),
                      ),
                      const SizedBox(height: 24),
                      _SalleFavorite(nom: vm.salleFavorite),
                      const SizedBox(height: 16),
                      vm.type == TypeLigne.voie
                          ? _StatsVoie(vm: vm)
                          : _BlocStats(titre: 'Ascensions', stats: vm.tete),
                      const Divider(height: 32),
                      _Preferences(
                          profil: vm.profilFavori, style: vm.styleFavori),
                      const SizedBox(height: 16),
                      _Niveau(
                          cotation: vm.cotationMaxi, nbSeances: vm.nbSeances),
                      const SizedBox(height: 16),
                      const _BoutonCarnet(),
                      const SizedBox(height: 24),
                    ]),
    );
  }
}

class _BarreActions extends StatelessWidget {
  const _BarreActions();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(children: [
          IconButton(
            tooltip: 'Se déconnecter',
            onPressed: () => context.read<SessionController>().deconnecter(),
            icon: const Icon(Icons.logout),
          ),
          _BoutonPage(icone: Icons.fitness_center, page: const SuiviScreen()),
          const Spacer(),
          // TODO: choix de la langue (intl : fichiers .arb FR / EN / PT / ES)
          IconButton(onPressed: () {}, icon: const Icon(Icons.language)),
          _BoutonPage(
              icone: Icons.feedback_outlined, page: const RetourScreen()),
          _BoutonPage(icone: Icons.settings, page: const AccountScreen()),
        ]),
      );
}

// Icône qui ouvre une page
class _BoutonPage extends StatelessWidget {
  final IconData icone;
  final Widget page;
  const _BoutonPage({required this.icone, required this.page});

  @override
  Widget build(BuildContext context) => IconButton(
        icon: Icon(icone),
        onPressed: () =>
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => page)),
      );
}

class _Identite extends StatelessWidget {
  final String nom;
  const _Identite({required this.nom});

  @override
  Widget build(BuildContext context) => Column(children: [
        const CircleAvatar(
          radius: 50,
          backgroundColor: Color(0xFF1B2F55),
          child: Icon(Icons.person, size: 64, color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(nom,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      ]);
}

class _SalleFavorite extends StatelessWidget {
  final String? nom;
  const _SalleFavorite({required this.nom});

  @override
  Widget build(BuildContext context) => Column(children: [
        const Text('Salle préférée', style: TextStyle(fontSize: 18)),
        const SizedBox(height: 4),
        Text(nom ?? '-',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
      ]);
}

class _StatsVoie extends StatelessWidget {
  final AccountViewModel vm;
  const _StatsVoie({required this.vm});

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(children: [
          Expanded(
              child: _BlocStats(titre: 'Moulinette', stats: vm.moulinette)),
          const VerticalDivider(width: 1),
          Expanded(child: _BlocStats(titre: 'Tête', stats: vm.tete)),
        ]),
      );
}

class _BlocStats extends StatelessWidget {
  final String titre;
  final StatsGrimpe stats;
  const _BlocStats({required this.titre, required this.stats});

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(titre, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          Chiffre(valeur: '${stats.top}', label: 'Top', taille: 24),
          Chiffre(valeur: '${stats.flash}', label: 'Flash', taille: 24),
        ]),
      ]);
}

class _Preferences extends StatelessWidget {
  final String? profil, style;
  const _Preferences({required this.profil, required this.style});

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(children: [
          Expanded(child: _Preference(titre: 'Profil favori', valeur: profil)),
          const VerticalDivider(width: 1),
          Expanded(child: _Preference(titre: 'Style favori', valeur: style)),
        ]),
      );
}

class _Preference extends StatelessWidget {
  final String titre;
  final String? valeur;
  const _Preference({required this.titre, required this.valeur});

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(titre, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 8),
        Etiquette(texte: valeur ?? '-', couleur: AppTheme.fondEtiquette),
      ]);
}

class _Niveau extends StatelessWidget {
  final String? cotation;
  final int nbSeances;
  const _Niveau({required this.cotation, required this.nbSeances});

  @override
  Widget build(BuildContext context) => Column(children: [
        const Text('Grade', style: TextStyle(fontSize: 18)),
        const SizedBox(height: 8),
        GradeBadge(cotation: cotation, size: 68, fontSize: 24),
        const SizedBox(height: 6),
        Text('$nbSeances séances enregistrées',
            style: const TextStyle(fontSize: 11)),
      ]);
}

class _BoutonCarnet extends StatelessWidget {
  const _BoutonCarnet();

  @override
  Widget build(BuildContext context) => Center(
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accent,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const CarnetScreen())),
          child: const Text('Mon Carnet',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ),
      );
}
