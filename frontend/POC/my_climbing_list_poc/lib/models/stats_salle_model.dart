/// Nombre d'ouvertures d'une cotation. Les cotations « + » sont regroupées
/// avec leur cotation de base (6a+ compte dans 6a).
class StatCotation {
  const StatCotation(
      {required this.cotation, required this.total, required this.enTete});

  final String cotation;
  final int total, enTete;

  int get moulinette => total - enTete;
}

/// Part des ouvertures ayant un style ou une propriété donnée.
class Repartition {
  const Repartition(
      {required this.nom,
      required this.nombre,
      required this.total,
      this.couleurHex});

  final String nom;
  final int nombre, total;
  final String? couleurHex;

  int get pourcentage => total == 0 ? 0 : (nombre * 100 / total).round();
}
