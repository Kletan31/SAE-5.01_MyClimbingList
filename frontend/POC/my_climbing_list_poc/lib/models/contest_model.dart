import 'package:my_climbing_list_poc/models/ligne_model.dart';

/// Statut calculé par l'API à partir des dates ; [valeur] est son nom dans l'API.
enum StatutContest {
  permanent('permanent'),
  aVenir('a_venir'),
  enCours('en_cours'),
  termine('termine');

  final String valeur;
  const StatutContest(this.valeur);
}

class Contest {
  final int id;
  final String nom;
  final String? descriptionCourte, description;
  final TypeLigne type;
  final StatutContest statut;
  final List<int> idSalles; // vide = proposé dans toutes les salles
  final DateTime? dateDebut, dateFin; // null = contest permanent
  final String? cotationMin, cotationMax; // permanent : lignes concernées
  final List<int> idLignes; // événement : lignes choisies
  final bool payant; // payant : inscription validée par le staff
  final bool parEquipe, avecZone, avecDegaines, masquerCotations;
  final int? maxParticipants; // null = pas de limite
  final int nbParticipants;

  Contest({
    required this.id,
    required this.nom,
    required this.type,
    required this.statut,
    this.descriptionCourte,
    this.description,
    this.idSalles = const [],
    this.dateDebut,
    this.dateFin,
    this.cotationMin,
    this.cotationMax,
    this.idLignes = const [],
    this.payant = false,
    this.parEquipe = false,
    this.avecZone = false,
    this.avecDegaines = false,
    this.masquerCotations = false,
    this.maxParticipants,
    this.nbParticipants = 0,
  });

  // Calculés depuis les dates, pour un jour donné ; [statut] vient de l'API
  bool get permanent => dateFin == null;

  bool termine(DateTime jour) => !permanent && dateFin!.isBefore(_jour(jour));

  bool enCours(DateTime jour) =>
      !permanent &&
      !termine(jour) &&
      (dateDebut == null || !dateDebut!.isAfter(_jour(jour)));

  bool dansSalle(int salleId) => idSalles.isEmpty || idSalles.contains(salleId);

  static DateTime _jour(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime? _date(String? s) => s == null ? null : DateTime.parse(s);

  factory Contest.fromJson(Map<String, dynamic> j) => Contest(
        id: j['id'],
        nom: j['nom'],
        descriptionCourte: j['description_courte'],
        description: j['description'],
        type: TypeLigne.values.byName(j['type']),
        statut: StatutContest.values.firstWhere((s) => s.valeur == j['statut']),
        idSalles: List<int>.from(j['id_salles'] ?? const []),
        dateDebut: _date(j['date_debut']),
        dateFin: _date(j['date_fin']),
        cotationMin: j['cotation_min'],
        cotationMax: j['cotation_max'],
        idLignes: List<int>.from(j['id_lignes'] ?? const []),
        payant: j['payant'] ?? false,
        parEquipe: j['par_equipe'],
        avecZone: j['avec_zone'],
        avecDegaines: j['avec_degaines'],
        masquerCotations: j['masquer_cotations'],
        maxParticipants: j['max_participants'],
        nbParticipants: j['nb_participants'],
      );
}
