class Suivi {
  final int idSalle;
  final DateTime creeLe;

  Suivi({required this.idSalle, required this.creeLe});

  factory Suivi.fromJson(Map<String, dynamic> j) =>
      Suivi(idSalle: j['id_salle'], creeLe: DateTime.parse(j['cree_le']));
}
