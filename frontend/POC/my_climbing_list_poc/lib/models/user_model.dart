class User {
  final int id;
  final String nom, prenom, nomUtilisateur, motDePasse, mail, genre;
  final DateTime dateInscription;

  User(
      {required this.id,
      required this.nom,
      required this.prenom,
      required this.nomUtilisateur,
      required this.motDePasse,
      required this.mail,
      required this.genre,
      required this.dateInscription});

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'],
        nom: j['nom'],
        prenom: j['prenom'],
        nomUtilisateur: j['nom_utilisateur'],
        motDePasse: j['mot_de_passe'],
        mail: j['mail'],
        genre: j['genre'],
        dateInscription: DateTime.parse(j['date_inscription']),
      );

  User copyWith(
          {String? nom,
          String? prenom,
          String? nomUtilisateur,
          String? mail,
          String? genre}) =>
      User(
        id: id,
        nom: nom ?? this.nom,
        prenom: prenom ?? this.prenom,
        nomUtilisateur: nomUtilisateur ?? this.nomUtilisateur,
        motDePasse: motDePasse,
        mail: mail ?? this.mail,
        genre: genre ?? this.genre,
        dateInscription: dateInscription,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'prenom': prenom,
        'nom_utilisateur': nomUtilisateur,
        'mot_de_passe': motDePasse,
        'mail': mail,
        'genre': genre,
        'date_inscription': dateInscription.toIso8601String().split('T').first,
      };
}
