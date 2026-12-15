// Une ligne d'un contest cochée « Top » par un grimpeur
class TopContest {
  final int idContest, idUser, idSalle, idLigne;

  TopContest({
    required this.idContest,
    required this.idUser,
    required this.idSalle,
    required this.idLigne,
  });

  factory TopContest.fromJson(Map<String, dynamic> j) => TopContest(
        idContest: j['id_contest'],
        idUser: j['id_user'],
        idSalle: j['id_salle'],
        idLigne: j['id_ligne'],
      );

  Map<String, dynamic> toJson() => {
        'id_contest': idContest,
        'id_user': idUser,
        'id_salle': idSalle,
        'id_ligne': idLigne,
      };
}
