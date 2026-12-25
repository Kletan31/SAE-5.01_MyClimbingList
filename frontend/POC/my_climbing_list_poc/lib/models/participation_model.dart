// Inscription d'un grimpeur à un contest, dans une salle
enum StatutParticipation { valide, enAttente, refuse }

class Participation {
  final int idContest, idUser, idSalle;
  final StatutParticipation statut;

  Participation({
    required this.idContest,
    required this.idUser,
    required this.idSalle,
    required this.statut,
  });

  bool get validee => statut == StatutParticipation.valide;
  bool get refusee => statut == StatutParticipation.refuse;

  factory Participation.fromJson(Map<String, dynamic> j) => Participation(
        idContest: j['id_contest'],
        idUser: j['id_user'],
        idSalle: j['id_salle'],
        statut: switch (j['statut']) {
          'en_attente' => StatutParticipation.enAttente,
          'refuse' => StatutParticipation.refuse,
          _ => StatutParticipation.valide,
        },
      );

  Map<String, dynamic> toJson() => {
        'id_contest': idContest,
        'id_user': idUser,
        'id_salle': idSalle,
        'statut': switch (statut) {
          StatutParticipation.valide => 'valide',
          StatutParticipation.enAttente => 'en_attente',
          StatutParticipation.refuse => 'refuse',
        },
      };
}
