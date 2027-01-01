import 'package:my_climbing_list_poc/models/ligne_model.dart';

// Une ligne du classement Alti Ligue, calculée par le serveur
class Classement {
  final TypeLigne type;
  final int rang, score, top, idUser;
  final int? idSalle;
  final String pseudo;
  final String? cotationMax;
  final bool enProgression;
  final DateTime date;

  Classement({
    required this.type,
    required this.rang,
    required this.idUser,
    required this.pseudo,
    required this.score,
    required this.top,
    this.cotationMax,
    this.idSalle,
    required this.enProgression,
    required this.date,
  });

  factory Classement.fromJson(Map<String, dynamic> j) => Classement(
        type: TypeLigne.values.byName(j['type']),
        rang: j['rang'],
        idUser: j['id_user'],
        pseudo: j['pseudo'],
        score: j['score'],
        top: j['top'],
        cotationMax: j['cotation_max'],
        idSalle: j['id_salle'],
        enProgression: j['en_progression'],
        date: DateTime.parse(j['date']),
      );
}
