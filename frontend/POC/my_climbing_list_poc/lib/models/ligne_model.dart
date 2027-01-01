import 'package:my_climbing_list_poc/models/plan_salle_model.dart';
import 'package:my_climbing_list_poc/models/propriete_model.dart';

enum TypeLigne { voie, bloc }

/// Statut d'une ligne et filtre du topo ; [valeur] est son nom dans l'API.
///
/// [toutes] ne sert que de filtre : une ligne est active ou démontée.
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
  final String type;
  final String? cotation; // null = masquée par la salle
  final String? couleur, couleurHex, style, secteur, nom, ouvreur;
  final Propriete propriete;
  final DateTime dateCreation;
  final DateTime? dateDemontage;
  final StatutLigne statut;
  final bool nouvelle;
  final bool enTete; // faisable en tête, toujours false pour un bloc

  Ligne(
      {required this.id,
      required this.salleId,
      this.relais,
      required this.proprieteId,
      required this.propriete,
      required this.type,
      this.style,
      this.cotation,
      this.couleur,
      this.couleurHex,
      this.secteur,
      this.nom,
      this.ouvreur,
      required this.dateCreation,
      this.dateDemontage,
      this.statut = StatutLigne.active,
      this.nouvelle = false,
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
        couleurHex: j['couleur_hex'],
        secteur: j['secteur'],
        nom: j['nom'],
        ouvreur: j['ouvreur'],
        dateCreation: DateTime.parse(j['date_creation']),
        dateDemontage: j['date_demontage'] == null
            ? null
            : DateTime.parse(j['date_demontage']),
        statut: StatutLigne.values.firstWhere((s) => s.valeur == j['statut']),
        nouvelle: j['nouvelle'],
        enTete: j['en_tete'] ?? false,
      );
}
