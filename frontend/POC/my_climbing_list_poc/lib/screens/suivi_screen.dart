import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';
import 'package:my_climbing_list_poc/theme/app_theme.dart';
import 'package:my_climbing_list_poc/viewmodels/suivi_viewmodel.dart';
import 'package:my_climbing_list_poc/widgets/app_header.dart';
import 'package:provider/provider.dart';

// Couleurs de l'état sélectionné (reprises de l'app web)
const _vert = Color(0xFF198754);
const _fondVert = Color(0xFFF0FFF4);
const _bordure = Color(0xFFE0E0E0);

class SuiviScreen extends StatelessWidget {
  const SuiviScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) =>
            SuiviViewModel(context.read<ApiService>())..charger(),
        child: const _SuiviView(),
      );
}

class _SuiviView extends StatelessWidget {
  const _SuiviView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SuiviViewModel>();

    return Scaffold(
      appBar: const AppHeader(title: 'Suivi'),
      body: SafeArea(
        child: vm.chargement
            ? const Center(child: CircularProgressIndicator())
            : vm.erreur != null
                ? Center(child: Text('Erreur : ${vm.erreur}'))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(12, 0, 12, 24),
                        child: Text(
                          "Sélectionne les salles autorisées à consulter tes "
                          "séances afin de te proposer un suivi "
                          "d'entraînement personnalisé.",
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, color: Colors.black54),
                        ),
                      ),
                      for (final s in vm.salles)
                        _CarteSalle(
                          salle: s,
                          selectionnee: vm.estSelectionnee(s.id),
                          onTap: () => vm.basculer(s.id),
                        ),
                      const SizedBox(height: 16),
                      const _BoutonEnregistrer(),
                    ],
                  ),
      ),
    );
  }
}

class _CarteSalle extends StatelessWidget {
  final Salle salle;
  final bool selectionnee;
  final VoidCallback onTap;

  const _CarteSalle(
      {required this.salle, required this.selectionnee, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final rayon = BorderRadius.circular(10);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selectionnee ? _fondVert : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: rayon,
          side: BorderSide(color: selectionnee ? _vert : _bordure),
        ),
        child: InkWell(
          borderRadius: rayon,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Column(children: [
              Text(
                salle.nom,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: selectionnee ? _vert : Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              // Toujours présente pour garder la même hauteur de carte
              Opacity(
                opacity: selectionnee ? 1 : 0,
                child: const Icon(Icons.check, size: 20, color: Colors.black87),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _BoutonEnregistrer extends StatelessWidget {
  const _BoutonEnregistrer();

  Future<void> _enregistrer(BuildContext context) async {
    final vm = context.read<SuiviViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      await vm.enregistrer();
      message =
          "Les autorisations de suivi d'entraînement ont été mises à jour.";
    } catch (e) {
      debugPrint('Suivi non enregistré : $e');
      message = "Impossible d'enregistrer les autorisations.";
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final enCours =
        context.select<SuiviViewModel, bool>((vm) => vm.enregistrement);
    return SizedBox(
      height: 48,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.pageAccent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        onPressed: enCours ? null : () => _enregistrer(context),
        child: const Text('Enregistrer mes choix'),
      ),
    );
  }
}
