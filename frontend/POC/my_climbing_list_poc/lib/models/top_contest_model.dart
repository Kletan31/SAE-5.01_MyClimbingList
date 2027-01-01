// Résultat d'un grimpeur sur une ligne d'un contest : top, zone ou dégaines
class TopContest {
  final int idContest, idUser, idSalle, idLigne;
  final String pseudo;
  final bool top, zone;
  final int? degaines;
  final DateTime date;

  TopContest({
    required this.idContest,
    required this.idUser,
    required this.pseudo,
    required this.idSalle,
    required this.idLigne,
    required this.top,
    required this.zone,
    this.degaines,
    required this.date,
  });

  factory TopContest.fromJson(Map<String, dynamic> j) => TopContest(
        idContest: j['id_contest'],
        idUser: j['id_user'],
        pseudo: j['pseudo'],
        idSalle: j['id_salle'],
        idLigne: j['id_ligne'],
        top: j['top'],
        zone: j['zone'],
        degaines: j['degaines'],
        date: DateTime.parse(j['date']),
      );
}
