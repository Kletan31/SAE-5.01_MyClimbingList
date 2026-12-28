import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/propriete_model.dart';

/// Ligne déjà grimpée par l'utilisateur, avec ses statistiques cumulées.
class LigneCarnet {
  final Ligne ligne;
  final int nbSeances, montees, tops, monteesTete, topsTete;
  final bool flash, flashTete, reussie;
  final DateTime premiereDate, derniereDate;

  LigneCarnet({
    required this.ligne,
    required this.nbSeances,
    required this.montees,
    required this.tops,
    required this.flash,
    required this.monteesTete,
    required this.topsTete,
    required this.flashTete,
    required this.reussie,
    required this.premiereDate,
    required this.derniereDate,
  });

  factory LigneCarnet.fromJson(Map<String, dynamic> j) => LigneCarnet(
        ligne: Ligne.fromJson(
          j['ligne'],
          propriete: Propriete.fromJson(j['ligne']['propriete']),
        ),
        nbSeances: j['nb_seances'],
        montees: j['montees'],
        tops: j['tops'],
        flash: j['flash'],
        monteesTete: j['montees_tete'],
        topsTete: j['tops_tete'],
        flashTete: j['flash_tete'],
        reussie: j['reussie'],
        premiereDate: DateTime.parse(j['premiere_date']),
        derniereDate: DateTime.parse(j['derniere_date']),
      );
}
