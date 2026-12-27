class User {
  final int id;
  final String email, nomUtilisateur, langue;
  final String? nom, prenom, genre;
  final int? salleFavoriteId;
  final DateTime dateInscription;

  User(
      {required this.id,
      required this.email,
      required this.nomUtilisateur,
      required this.langue,
      required this.dateInscription,
      this.nom,
      this.prenom,
      this.genre,
      this.salleFavoriteId});

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'],
        email: j['email'],
        nomUtilisateur: j['nom_utilisateur'],
        langue: j['langue'],
        dateInscription: DateTime.parse(j['date_inscription']),
        nom: j['nom'],
        prenom: j['prenom'],
        genre: j['genre'],
        salleFavoriteId: j['salle_favorite_id'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'nom_utilisateur': nomUtilisateur,
        'langue': langue,
        'date_inscription': dateInscription.toIso8601String().split('T').first,
        'nom': nom,
        'prenom': prenom,
        'genre': genre,
        'salle_favorite_id': salleFavoriteId,
      };
}
