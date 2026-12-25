import 'dart:math';

import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/models/stats_salle_model.dart';
import 'package:my_climbing_list_poc/theme/app_theme.dart';

/// Histogramme du nombre d'ouvertures par cotation. Les voies faisables en
/// tête sont empilées sous les autres ; toucher une barre affiche son détail.
class GrapheCotations extends StatelessWidget {
  const GrapheCotations(
      {super.key, required this.cotations, this.hauteur = 320});

  final List<StatCotation> cotations;
  final double hauteur;

  static const double _largeurAxe = 28;
  static const double _hauteurLabels = 24;
  static const double _margeHaut = 8;

  /// Plus petit pas « rond » (1, 2, 5, 10, 20…) donnant au plus 6 graduations.
  static int _pasAxe(int maximum) {
    for (var puissance = 1;; puissance *= 10) {
      for (final base in [1, 2, 5]) {
        if (base * puissance * 6 >= maximum) return base * puissance;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final maximum = cotations.fold(0, (m, c) => max(m, c.total));
    final pas = _pasAxe(maximum);
    final sommet = max(1, (maximum / pas).ceil()) * pas;
    final hauteurTrace = hauteur - _hauteurLabels - _margeHaut;
    final couleurs = Theme.of(context).colorScheme;

    return SizedBox(
      height: hauteur,
      child: Stack(children: [
        for (var valeur = 0; valeur <= sommet; valeur += pas)
          Positioned(
            left: 0,
            right: 0,
            bottom: _hauteurLabels + hauteurTrace * valeur / sommet - 8,
            height: 16,
            child: Row(children: [
              SizedBox(
                width: _largeurAxe - 6,
                child: Text('$valeur',
                    textAlign: TextAlign.right,
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(fontSize: 12, height: 1.2)),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Container(
                    height: 1,
                    color: couleurs.onSurface.withValues(alpha: 0.12)),
              ),
            ]),
          ),
        Positioned.fill(
          left: _largeurAxe,
          top: _margeHaut,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final c in cotations)
                Expanded(
                  child: _Barre(
                      stat: c, hauteurParUnite: hauteurTrace / sommet),
                ),
            ],
          ),
        ),
      ]),
    );
  }
}

class _Barre extends StatelessWidget {
  const _Barre({required this.stat, required this.hauteurParUnite});

  final StatCotation stat;
  final double hauteurParUnite;

  String get _detail {
    final total = '${stat.cotation} : ${stat.total} '
        'ouverture${stat.total > 1 ? 's' : ''}';
    return stat.enTete == 0 ? total : '$total, dont ${stat.enTete} en tête';
  }

  @override
  Widget build(BuildContext context) => Tooltip(
        message: _detail,
        triggerMode: TooltipTriggerMode.tap,
        child: ColoredBox(
          color: Colors.transparent, // toute la colonne réagit au toucher
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                constraints: const BoxConstraints(maxWidth: 24),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                child: ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(3)),
                  child: Column(children: [
                    Container(
                      height: stat.moulinette * hauteurParUnite,
                      color: AppTheme.pageAccent,
                    ),
                    Container(
                      height: stat.enTete * hauteurParUnite,
                      decoration: BoxDecoration(
                        color: AppTheme.tete,
                        border: stat.enTete > 0 && stat.moulinette > 0
                            ? Border(
                                top: BorderSide(
                                    color:
                                        Theme.of(context).colorScheme.surface))
                            : null,
                      ),
                    ),
                  ]),
                ),
              ),
              SizedBox(
                height: GrapheCotations._hauteurLabels,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(stat.cotation,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
