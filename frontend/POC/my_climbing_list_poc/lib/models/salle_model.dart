class Salle {
  final int id;
  final String nom, image, localisation;

  /// Fichier du plan 2D de la salle (ex. "3.svg"), null si la salle n'en a pas.
  final String? plan;

  Salle(
      {required this.id,
      required this.nom,
      required this.image,
      required this.localisation,
      this.plan});

  factory Salle.fromJson(Map<String, dynamic> j) => Salle(
        id: j['id'],
        nom: j['nom'],
        image: j['image'],
        localisation: j['localisation'],
        plan: j['plan'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'image': image,
        'localisation': localisation,
        'plan': plan,
      };
}
