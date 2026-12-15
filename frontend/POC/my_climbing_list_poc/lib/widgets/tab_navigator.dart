import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:my_climbing_list_poc/widgets/app_header.dart';

/// Pile de navigation propre à un onglet de la barre du bas.
///
/// [actif] vaut true quand l'onglet est affiché : les pages de l'onglet y
/// accèdent avec [TabNavigator.actifDe] pour réagir à l'arrivée sur l'onglet.
class TabNavigator extends StatelessWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  final String titre;
  final Widget racine;
  final ValueListenable<bool> actif;

  const TabNavigator({
    super.key,
    required this.navigatorKey,
    required this.titre,
    required this.racine,
    required this.actif,
  });

  /// null si [context] n'est pas dans un onglet.
  static ValueListenable<bool>? actifDe(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_OngletActif>()?.actif;

  @override
  Widget build(BuildContext context) => _OngletActif(
        actif: actif,
        child: Navigator(
          key: navigatorKey,
          onGenerateRoute: (_) => MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: AppHeader(title: titre),
              body: racine,
            ),
          ),
        ),
      );
}

class _OngletActif extends InheritedWidget {
  const _OngletActif({required this.actif, required super.child});

  final ValueListenable<bool> actif;

  @override
  bool updateShouldNotify(_OngletActif ancien) => actif != ancien.actif;
}
