import 'package:flutter/foundation.dart';
import 'package:my_climbing_list_poc/models/contest_model.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/participation_model.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/models/top_contest_model.dart';
import 'package:my_climbing_list_poc/repositories/contest_repository.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';

// Format « 1000 points » : chaque ligne vaut 1000 points,
// partagés entre tous les grimpeurs qui l'ont toppée
const int pointsParLigne = 1000;

enum OngletResultat { classement, topo }

enum FiltreGenre { general, femmes, hommes }

class Rang {
  final int rang, score;
  final String pseudo;
  Rang(this.rang, this.pseudo, this.score);
}

// Page d'un contest dans une salle : infos, classement et topo
class ContestDetailViewModel extends ChangeNotifier {
  final ContestRepository _repo;
  final Salle salle;
  late final void Function() _desabonner;
  bool _disposed = false;

  ContestDetailViewModel(this._repo, ApiEvents events,
      {required this.contest, required this.salle}) {
    _desabonner = events.ecouter({
      Ressource.contests,
      Ressource.lignes,
      Ressource.users,
      Ressource.participations,
      Ressource.tops,
    }, charger);
  }

  Contest contest;
  bool chargement = true;
  bool envoi = false; // inscription en cours d'envoi
  String? erreur;
  List<Ligne> lignes = [];
  List<Participation> _participations = [];
  List<TopContest> _tops = [];
  int? _monId; // id de l'utilisateur connecté
  OngletResultat onglet = OngletResultat.classement;
  FiltreGenre filtre = FiltreGenre.general;

  Future<void> charger() async {
    try {
      _monId ??= (await _repo.profil()).id;
      contest = await _repo.contest(contest.id) ?? contest;
      lignes = await _repo.lignes(contest, salle.id);
      _participations = await _repo.participations(contest, salle.id);
      _tops = await _repo.tops(contest, salle.id);
      erreur = null;
    } catch (e) {
      erreur = e.toString();
    }
    if (_disposed) return;
    chargement = false;
    notifyListeners();
  }

  // ---------- Inscription ----------

  Participation? get _maParticipation =>
      _participations.where((p) => p.idUser == _monId).firstOrNull;

  bool get inscrit => _maParticipation != null;

  bool get enAttente =>
      _maParticipation?.statut == StatutParticipation.enAttente;

  bool get refuse => _maParticipation?.refusee ?? false;

  // Le badge : inscriptions acceptées (accepted_count de l'app web)
  int get nbParticipants => _participations.where((p) => p.validee).length;

  // Un contest permanent n'est jamais terminé
  bool get termine => contest.termine(DateTime.now());

  bool get aCommence {
    final debut = contest.dateDebut;
    return contest.permanent || debut == null || !debut.isAfter(DateTime.now());
  }

  bool get enCours => aCommence && !termine;

  // Payant : inscription acceptée. Gratuit : tout sauf refusée.
  bool get acces =>
      inscrit && (contest.payant ? _maParticipation!.validee : !refuse);

  // Comme l'app web : terminé, ou en cours et inscrit -> classement et topo
  bool get afficheResultats => termine || (enCours && acces);

  // On ne coche des tops que pendant le contest
  bool get peutCocher => enCours && acces;

  Future<void> participer() async {
    if (envoi) return;
    envoi = true;
    notifyListeners();
    try {
      await _repo.participer(contest, salle.id);
      // recharge tout de suite (l'événement API arrive aussi, sans effet)
      _participations = await _repo.participations(contest, salle.id);
      erreur = null;
    } catch (e) {
      erreur = e.toString();
    }
    if (_disposed) return;
    envoi = false;
    notifyListeners();
  }

  // ---------- Topo ----------

  Set<int> get _valides =>
      {for (final p in _participations.where((p) => p.validee)) p.idUser};

  // Un résultat peut être une zone sans top : il ne rapporte pas de points
  Iterable<TopContest> get _topsValides =>
      _tops.where((t) => t.top && _valides.contains(t.idUser));

  int _nbTops(int idLigne) =>
      _topsValides.where((t) => t.idLigne == idLigne).length;

  // Ligne toppée : sa valeur actuelle (1000 / toppeurs).
  // Sinon : ce qu'elle rapporterait au prochain top (1000 / (toppeurs + 1)).
  int pointsLigne(Ligne l) {
    final n = _nbTops(l.id);
    return aTop(l) && n > 0 ? pointsParLigne ~/ n : pointsParLigne ~/ (n + 1);
  }

  bool aTop(Ligne l) => _tops.any((t) => t.top && _estMonResultat(t, l));

  bool _estMonResultat(TopContest t, Ligne l) =>
      t.idUser == _monId && t.idLigne == l.id;

  Future<void> basculerTop(Ligne l) async {
    final participation = _maParticipation;
    if (!peutCocher || participation == null) return;
    final top = !aTop(l);
    // affichage immédiat, confirmé par le rechargement
    if (top) {
      _tops = [
        ..._tops,
        TopContest(
            idContest: contest.id,
            idUser: participation.idUser,
            pseudo: participation.pseudo,
            idSalle: salle.id,
            idLigne: l.id,
            top: true,
            zone: false,
            date: DateTime.now()),
      ];
    } else {
      _tops = _tops.where((t) => !_estMonResultat(t, l)).toList();
    }
    notifyListeners();
    try {
      await _repo.marquerTop(contest, l, top);
    } catch (e) {
      erreur = e.toString();
      await charger();
    }
  }

  // ---------- Classement ----------

  List<Rang> get classement {
    // TODO : l'API ne donne pas le genre des participants
    if (filtre != FiltreGenre.general) return const [];

    final pseudos = {for (final p in _participations) p.idUser: p.pseudo};
    final idLignes = {for (final l in lignes) l.id};
    final totaux = <int, double>{for (final id in _valides) id: 0};
    for (final t in _topsValides.where((t) => idLignes.contains(t.idLigne))) {
      totaux[t.idUser] =
          totaux[t.idUser]! + pointsParLigne / _nbTops(t.idLigne);
    }
    final scores = totaux.map((id, s) => MapEntry(id, s.round()));
    final liste = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    // ex aequo : même rang
    return [
      for (final e in liste)
        Rang(
          1 + liste.where((o) => o.value > e.value).length,
          pseudos[e.key] ?? 'Grimpeur ${e.key}',
          e.value,
        ),
    ];
  }

  void changerOnglet(OngletResultat o) {
    onglet = o;
    notifyListeners();
  }

  void changerFiltre(FiltreGenre f) {
    filtre = f;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _desabonner();
    super.dispose();
  }
}
