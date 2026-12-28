import 'package:my_climbing_list_poc/models/plan_salle_model.dart';
import 'package:my_climbing_list_poc/models/propriete_model.dart';

enum TypeLigne { voie, bloc }

/// Filtre du topo ; [valeur] est le nom attendu par l'API.
enum StatutLigne {
  active('actif'),
  demontee('demonte'),
  toutes('tous');

  final String valeur;
  const StatutLigne(this.valeur);
}

class Ligne {
  final int id, salleId;
  final int? relais;
  final int proprieteId;
  final String? secteur;
  final String type, cotation, couleur, style;
  final Propriete propriete;
  final DateTime dateCreation;
  final bool enTete; // faisable en tête, toujours false pour un bloc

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
      required this.dateCreation,
      this.enTete = false});

  TypeLigne? get typeLigne => TypeLigne.values.asNameMap()[type];

  /// Identifiant de la zone du plan 2D ("R7" pour une voie au relais 7,
  /// "S7" pour un bloc du secteur 7), null si l'ouverture n'est pas placée.
  String? get zoneId {
    final t = typeLigne;
    final r = relais;
    return t == null || r == null ? null : ZonePlan.idPour(t, r);
  }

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
        enTete: j['en_tete'] ?? false,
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
        'en_tete': enTete,
      };
}
