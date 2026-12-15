import 'package:my_climbing_list_poc/models/grimpe_model.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';

/// Part des ouvertures d'un type qu'un utilisateur a réussies (au moins un top).
class Progression {
  final int reussies, total;

  const Progression({required this.reussies, required this.total});

  static const aucune = Progression(reussies: 0, total: 0);

  double get taux => total == 0 ? 0 : reussies / total;

  factory Progression.fromJson(Map<String, dynamic> j) =>
      Progression(reussies: j['reussies'], total: j['total']);

  Map<String, dynamic> toJson() => {'reussies': reussies, 'total': total};
}

/// Progression d'un utilisateur dans une salle, pour les voies et les blocs.
class ProgressionSalle {
  final int salleId;
  final Progression voie, bloc;

  const ProgressionSalle({
    required this.salleId,
    required this.voie,
    required this.bloc,
  });

  Progression de(TypeLigne type) => switch (type) {
        TypeLigne.voie => voie,
        TypeLigne.bloc => bloc,
      };

  factory ProgressionSalle.fromJson(Map<String, dynamic> j) => ProgressionSalle(
        salleId: j['salle_id'],
        voie: Progression.fromJson(j['voie']),
        bloc: Progression.fromJson(j['bloc']),
      );

  Map<String, dynamic> toJson() =>
      {'salle_id': salleId, 'voie': voie.toJson(), 'bloc': bloc.toJson()};

  
  static List<ProgressionSalle> calculer({
    required Iterable<Ligne> lignes,
    required Iterable<Grimpe> grimpesUtilisateur,
  }) {
    final lignesReussies = {
      for (final g in grimpesUtilisateur)
        if (g.top > 0) g.idLigne,
    };
    final totaux = <(int, TypeLigne), int>{};
    final reussies = <(int, TypeLigne), int>{};
    for (final ligne in lignes) {
      final type = ligne.typeLigne;
      if (type == null) continue;
      final cle = (ligne.salleId, type);
      totaux.update(cle, (n) => n + 1, ifAbsent: () => 1);
      if (lignesReussies.contains(ligne.id)) {
        reussies.update(cle, (n) => n + 1, ifAbsent: () => 1);
      }
    }

    Progression progression(int salleId, TypeLigne type) => Progression(
          reussies: reussies[(salleId, type)] ?? 0,
          total: totaux[(salleId, type)] ?? 0,
        );

    final salles = {for (final (salleId, _) in totaux.keys) salleId};
    return [
      for (final salleId in salles)
        ProgressionSalle(
          salleId: salleId,
          voie: progression(salleId, TypeLigne.voie),
          bloc: progression(salleId, TypeLigne.bloc),
        ),
    ];
  }
}
