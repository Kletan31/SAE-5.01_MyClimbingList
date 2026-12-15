import 'package:my_climbing_list_poc/models/propriete_model.dart';

enum TypeLigne { voie, bloc }

class Ligne {
  final int id, salleId;
  final int? relais;
  final int proprieteId;
  final String? secteur;
  final String type, cotation, couleur, style;
  final Propriete propriete;
  final DateTime dateCreation;

  Ligne(
      {required this.id,
      required this.salleId,
      this.relais,
      required this.proprieteId,
      required this.propriete,
      required this.type,
      required this.style,
      required this.cotation,
      required this.couleur,
      required this.secteur,
      required this.dateCreation});

  factory Ligne.fromJson(Map<String, dynamic> j,
          {required Propriete propriete}) =>
      Ligne(
        id: j['id'],
        salleId: j['salle_id'],
        relais: j['relais'],
        proprieteId: j['propriete_id'],
        propriete: propriete,
        type: j['type'],
        style: j['style'],
        cotation: j['cotation'],
        couleur: j['couleur'],
        secteur: j['secteur'],
        dateCreation: DateTime.parse(j['date_creation']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'salle_id': salleId,
        'relais': relais,
        'propriete_id': proprieteId,
        'type': type,
        'style': style,
        'cotation': cotation,
        'couleur': couleur,
        'secteur': secteur,
        'date_creation': dateCreation.toIso8601String().split('T').first,
      };
}
