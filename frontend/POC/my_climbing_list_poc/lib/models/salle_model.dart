class Salle {
  final int id;
  final String nom;

  final String? image, ville, pays, plan;
  final bool masquerCotationsRecentes;

  Salle(
      {required this.id,
      required this.nom,
      this.image,
      this.ville,
      this.pays,
      this.plan,
      required this.masquerCotationsRecentes});

  factory Salle.fromJson(Map<String, dynamic> j) => Salle(
        id: j['id'],
        nom: j['nom'],
        image: j['image'],
        ville: j['ville'],
        pays: j['pays'],
        plan: j['plan'],
        masquerCotationsRecentes: j['masquer_cotations_recentes']
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'image': image,
        'ville': ville,
        'pays': pays,
        'plan': plan,
        'masquer_cotations_recentes': masquerCotationsRecentes
      };
}
