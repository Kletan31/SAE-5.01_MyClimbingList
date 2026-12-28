class Grimpe {
  final int idGrimpe, idSeance, idLigne, montee, top;
  final bool flash;

  Grimpe(
      {required this.idGrimpe,
      required this.idSeance,
      required this.idLigne,
      required this.montee,
      required this.top,
      required this.flash});

  factory Grimpe.fromJson(Map<String, dynamic> j) => Grimpe(
        idGrimpe: j['id_grimpe'],
        idSeance: j['id_seance'],
        idLigne: j['id_ligne'],
        montee: j['montee'],
        top: j['top'],
        flash: j['flash'],
      );

  Map<String, dynamic> toJson() => {
        'id_grimpe': idGrimpe,
        'id_seance': idSeance,
        'id_ligne': idLigne,
        'montee': montee,
        'top': top,
        'flash': flash,
      };
}

/// Grimpe saisie par l'utilisateur, pas encore enregistrée par l'API.
///
/// Les champs « tête » sont refusés par l'API si la ligne ne peut pas être
/// faite en tête.
class GrimpeSaisie {
  final int ligneId, montee, top;
  final bool flash;
  final int? monteeTete, topTete;
  final bool? flashTete;

  GrimpeSaisie({
    required this.ligneId,
    required this.montee,
    required this.top,
    this.flash = false,
    this.monteeTete,
    this.topTete,
    this.flashTete,
  });

  Map<String, dynamic> toJson() => {
        'ligne_id': ligneId,
        'montee': montee,
        'top': top,
        'flash': flash,
        if (monteeTete != null) 'montee_tete': monteeTete,
        if (topTete != null) 'top_tete': topTete,
        if (flashTete != null) 'flash_tete': flashTete,
      };
}
