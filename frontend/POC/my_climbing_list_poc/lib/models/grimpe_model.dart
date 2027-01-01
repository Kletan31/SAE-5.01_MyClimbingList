class Grimpe {
  final int idGrimpe, idSeance, idLigne;
  final int montee, top, monteeTete, topTete;
  final bool flash, flashTete;

  Grimpe(
      {required this.idGrimpe,
      required this.idSeance,
      required this.idLigne,
      required this.montee,
      required this.top,
      required this.flash,
      this.monteeTete = 0,
      this.topTete = 0,
      this.flashTete = false});

  factory Grimpe.fromJson(Map<String, dynamic> j) => Grimpe(
        idGrimpe: j['id'],
        idSeance: j['seance_id'],
        idLigne: j['ligne_id'],
        montee: j['montee'],
        top: j['top'],
        flash: j['flash'],
        monteeTete: j['montee_tete'],
        topTete: j['top_tete'],
        flashTete: j['flash_tete'],
      );
}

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
