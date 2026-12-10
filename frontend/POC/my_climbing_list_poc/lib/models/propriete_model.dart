class Propriete {
  final int id;
  final String nom, couleurHex;

  const Propriete({
    required this.id,
    required this.nom,
    required this.couleurHex,
  });

  factory Propriete.fromJson(Map<String, dynamic> j) => Propriete(
        id: j['id'],
        nom: j['nom'],
        couleurHex: j['couleur_hex'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'couleur_hex': couleurHex,
      };
}
