import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:my_climbing_list_poc/screens/auth/login_screen.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';
import 'package:my_climbing_list_poc/theme/app_theme.dart';
import 'package:my_climbing_list_poc/utils/format.dart';
import 'package:my_climbing_list_poc/viewmodels/parametres_viewmodel.dart';
import 'package:my_climbing_list_poc/widgets/app_header.dart';
import 'package:provider/provider.dart';

// Valeurs acceptées par le backend : M, F et X
const _genres = {
  'M': (icone: LucideIcons.mars, libelle: 'Homme'),
  'F': (icone: LucideIcons.venus, libelle: 'Femme'),
  'X': (icone: LucideIcons.circle, libelle: 'Autre'),
};

/// Page Paramètres : données personnelles et suppression du compte.
class AccountScreen extends StatelessWidget {
  final bool showHeader;

  const AccountScreen({super.key, this.showHeader = true});

  @override
  Widget build(BuildContext context) {
    final body = ChangeNotifierProvider(
      create: (context) => ParametresViewModel(
        context.read<ApiService>(),
        context.read<ApiEvents>(),
      )..charger(),
      child: const SafeArea(child: _ParametresView()),
    );

    return showHeader
        ? Scaffold(appBar: const AppHeader(title: 'Paramètres'), body: body)
        : body;
  }
}

class _ParametresView extends StatelessWidget {
  const _ParametresView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ParametresViewModel>();
    if (vm.chargement) return const Center(child: CircularProgressIndicator());
    if (vm.erreur != null) return Center(child: Text('Erreur : ${vm.erreur}'));
    if (vm.user == null) {
      return const Center(child: Text('Utilisateur introuvable'));
    }

    return CustomScrollView(slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
        sliver: SliverList.list(children: [
          const Text('Données Personnelles',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(
              'Membre depuis le : '
              '${formatDateLongue(vm.user!.dateInscription)}',
              textAlign: TextAlign.center),
          const SizedBox(height: 20),
          const _Champ(
            champ: ChampCompte.mail,
            titre: 'Adresse e-mail',
            info: 'Utilisée pour réinitialiser votre mot de passe',
            clavier: TextInputType.emailAddress,
          ),
          const _Champ(
            champ: ChampCompte.nomUtilisateur,
            titre: "Nom d'utilisateur",
            info: 'Le nom qui sera affiché lors des contests',
          ),
          const _Champ(
            champ: ChampCompte.nom,
            titre: 'Nom',
            info: 'Permet au staff de vous identifier lors des contests',
          ),
          const _Champ(
            champ: ChampCompte.prenom,
            titre: 'Prénom',
            info: 'Permet au staff de vous identifier lors des contests',
          ),
          const _Champ(
            champ: ChampCompte.genre,
            titre: 'Genre',
            info: 'Permet un classement par genre lors des contests',
          ),
          const SizedBox(height: 8),
          // Le bouton remplace le message dès qu'une donnée est modifiée
          if (vm.modifie)
            const Center(child: _BoutonSauvegarder())
          else
            const Text(
              "Données nécessaires à l'organisation des contests.\n"
              'Aucune exploitation commerciale.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w500),
            ),
        ]),
      ),
      // Lien en bas de l'écran, ou à la suite si le contenu défile
      const SliverFillRemaining(
        hasScrollBody: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: _LienSuppression(),
          ),
        ),
      ),
    ]);
  }
}

// Titre + crayon, puis la valeur (ou sa saisie) et la bulle d'information
class _Champ extends StatelessWidget {
  final ChampCompte champ;
  final String titre, info;
  final TextInputType? clavier;

  const _Champ(
      {required this.champ,
      required this.titre,
      required this.info,
      this.clavier});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ParametresViewModel>();
    final enEdition = vm.enEdition(champ);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Flexible(
            child: Text(titre,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          ),
          IconButton(
            icon: Icon(enEdition ? LucideIcons.pencilOff : LucideIcons.pencil),
            iconSize: 18,
            tooltip: enEdition ? 'Annuler' : 'Modifier',
            onPressed:
                vm.enregistrement ? null : () => vm.basculerEdition(champ),
          ),
        ]),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(children: [
            Expanded(
              child: champ == ChampCompte.genre
                  ? _Genre(vm: vm)
                  : enEdition
                      ? TextFormField(
                          initialValue: vm.saisie(champ),
                          autofocus: true,
                          autocorrect: false,
                          enabled: !vm.enregistrement,
                          keyboardType: clavier,
                          style: const TextStyle(fontSize: 18),
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.all(12),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (texte) => vm.saisir(champ, texte),
                        )
                      : Padding(
                          padding: const EdgeInsets.only(left: 13),
                          child: Text(vm.valeur(champ),
                              style: const TextStyle(
                                  fontSize: 18, fontStyle: FontStyle.italic)),
                        ),
            ),
            _Info(message: info),
          ]),
        ),
      ]),
    );
  }
}

class _Genre extends StatelessWidget {
  final ParametresViewModel vm;
  const _Genre({required this.vm});

  @override
  Widget build(BuildContext context) {
    final actuel = vm.valeur(ChampCompte.genre);

    if (!vm.enEdition(ChampCompte.genre)) {
      final genre = _genres[actuel];
      return Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 11),
          child: genre == null
              ? const Text('-', style: TextStyle(fontSize: 18))
              : Icon(genre.icone, size: 28, semanticLabel: genre.libelle),
        ),
      );
    }

    // Le genre enregistré en premier ; le choix en cours est plus grand
    final codes = [
      if (_genres.containsKey(actuel)) actuel,
      ..._genres.keys.where((code) => code != actuel),
    ];
    return Row(children: [
      for (final code in codes)
        IconButton(
          icon: Icon(_genres[code]!.icone),
          iconSize: vm.saisie(ChampCompte.genre) == code ? 30 : 22,
          color: Theme.of(context).colorScheme.onSurface,
          tooltip: _genres[code]!.libelle,
          onPressed: vm.enregistrement
              ? null
              : () => vm.saisir(ChampCompte.genre, code),
        ),
    ]);
  }
}

// Icône qui affiche une bulle à sa gauche quand on la touche
class _Info extends StatelessWidget {
  final String message;
  const _Info({required this.message});

  @override
  Widget build(BuildContext context) {
    final sombre = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: message,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 3),
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      textAlign: TextAlign.center,
      textStyle: const TextStyle(fontSize: 14, color: Colors.white),
      decoration: BoxDecoration(
        color: sombre ? AppTheme.separateur : const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(6),
      ),
      positionDelegate: (p) => Offset(
        p.target.dx - p.targetSize.width / 2 - p.tooltipSize.width,
        p.target.dy - p.tooltipSize.height / 2,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Icon(LucideIcons.info,
            size: 20,
            color: sombre ? const Color(0xFFA79BEA) : const Color(0xFF483D8B)),
      ),
    );
  }
}

class _BoutonSauvegarder extends StatelessWidget {
  const _BoutonSauvegarder();

  Future<void> _sauvegarder(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    final erreur = await context.read<ParametresViewModel>().enregistrer();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
          SnackBar(content: Text(erreur ?? 'Modifications prises en compte')));
  }

  @override
  Widget build(BuildContext context) {
    final enCours =
        context.select<ParametresViewModel, bool>((vm) => vm.enregistrement);
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.pageAccent,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      onPressed: enCours ? null : () => _sauvegarder(context),
      child: const Text('Sauvegarder'),
    );
  }
}

class _LienSuppression extends StatelessWidget {
  const _LienSuppression();

  Future<void> _supprimer(BuildContext context) async {
    final vm = context.read<ParametresViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    // Navigateur racine : la page est ouverte dans celui d'un onglet
    final navigator = Navigator.of(context, rootNavigator: true);

    final confirme = await showDialog<bool>(
      context: context,
      builder: (_) =>
          _PopupSuppression(pseudo: vm.valeur(ChampCompte.nomUtilisateur)),
    );
    if (confirme != true) return;

    try {
      await vm.supprimerCompte();
    } catch (e) {
      debugPrint('Compte non supprimé : $e');
      messenger.showSnackBar(
          const SnackBar(content: Text('Impossible de supprimer le compte.')));
      return;
    }
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) => TextButton(
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          textStyle: const TextStyle(
              fontSize: 12, decoration: TextDecoration.underline),
        ),
        onPressed: () => _supprimer(context),
        child: const Text('Suppression du compte'),
      );
}

// Demande de retaper son pseudo ; renvoie true si la suppression est confirmée
class _PopupSuppression extends StatefulWidget {
  final String pseudo;
  const _PopupSuppression({required this.pseudo});

  @override
  State<_PopupSuppression> createState() => _PopupSuppressionState();
}

class _PopupSuppressionState extends State<_PopupSuppression> {
  final _saisie = TextEditingController();
  String? _erreur;

  @override
  void dispose() {
    _saisie.dispose();
    super.dispose();
  }

  void _confirmer() {
    if (_saisie.text.trim() == widget.pseudo) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _erreur = 'Pseudo incorrect');
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Confirmer la suppression de votre compte',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: _saisie,
          autocorrect: false,
          decoration: InputDecoration(
            hintText: 'Votre pseudo',
            errorText: _erreur,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          Row(children: [
            Expanded(
              child: FilledButton(
                style: _style(AppTheme.pageAccent),
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Annuler'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: FilledButton(
                style: _style(const Color(0xFFDC3545)),
                onPressed: _confirmer,
                child: const Text('Confirmer'),
              ),
            ),
          ]),
        ],
      );

  ButtonStyle _style(Color fond) => FilledButton.styleFrom(
        backgroundColor: fond,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      );
}
