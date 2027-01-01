// Inscription d'un grimpeur à un contest, dans une salle
enum StatutParticipation { valide, enAttente, refuse }

class Participation {
  final int idContest, idUser, idSalle;
  final String pseudo;
  final StatutParticipation statut;
  final DateTime dateInscription;

  Participation({
    required this.idContest,
    required this.idUser,
    required this.pseudo,
    required this.idSalle,
    required this.statut,
    required this.dateInscription,
  });

  bool get validee => statut == StatutParticipation.valide;
  bool get refusee => statut == StatutParticipation.refuse;

  factory Participation.fromJson(Map<String, dynamic> j) => Participation(
        idContest: j['id_contest'],
        idUser: j['id_user'],
        pseudo: j['pseudo'],
        idSalle: j['id_salle'],
        statut: switch (j['statut']) {
          'en_attente' => StatutParticipation.enAttente,
          'refuse' => StatutParticipation.refuse,
          _ => StatutParticipation.valide,
        },
        dateInscription: DateTime.parse(j['date_inscription']),
      );
}
