import 'package:my_climbing_list_poc/models/grimpe_model.dart';

class Seance {
  final int idSeance, salleId, nbGrimpes;
  final DateTime date, creeLe, modifieLe;
  final List<Grimpe>? grimpes; // null = non demandées à l'API

  Seance(
      {required this.idSeance,
      required this.salleId,
      required this.nbGrimpes,
      required this.date,
      required this.creeLe,
      required this.modifieLe,
      this.grimpes});

  factory Seance.fromJson(Map<String, dynamic> j) => Seance(
        idSeance: j['id'],
        salleId: j['salle_id'],
        nbGrimpes: j['nb_grimpes'],
        date: DateTime.parse(j['date']),
        creeLe: DateTime.parse(j['cree_le']),
        modifieLe: DateTime.parse(j['modifie_le']),
        grimpes: _lireGrimpes(j['grimpes']),
      );

  static List<Grimpe>? _lireGrimpes(List<dynamic>? grimpes) {
    if (grimpes == null) return null;
    return [for (final json in grimpes) Grimpe.fromJson(json)];
  }
}
