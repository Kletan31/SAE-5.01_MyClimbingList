import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_climbing_list_poc/models/classement_model.dart';
import 'package:my_climbing_list_poc/models/contest_model.dart';
import 'package:my_climbing_list_poc/models/cotation.dart';
import 'package:my_climbing_list_poc/models/grimpe_model.dart';
import 'package:my_climbing_list_poc/models/ligne_carnet_model.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/participation_model.dart';
import 'package:my_climbing_list_poc/models/progression_model.dart';
import 'package:my_climbing_list_poc/models/propriete_model.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/models/seance_model.dart';
import 'package:my_climbing_list_poc/models/stats_salle_model.dart';
import 'package:my_climbing_list_poc/models/suivi_model.dart';
import 'package:my_climbing_list_poc/models/top_contest_model.dart';
import 'package:my_climbing_list_poc/models/user_model.dart';

// Contrat entre les modèles et l'API (backend/src/Api/Presenter.php).
//
// Les modèles sont lus en « dynamic » le temps de leur correction : un champ
// manquant fait échouer son test au lieu d'empêcher tout le fichier de
// compiler. Une fois tous les tests verts, remplacer « dynamic » par « final ».

const _salle = {
  'id': 1,
  'nom': 'Montaudran',
  'ville': 'Toulouse',
  'pays': 'FR',
  'image': 'http://localhost:8000/uploads/salles/montaudran.jpg',
  'plan': 'http://localhost:8000/uploads/plans/montaudran.svg',
  'masquer_cotations_recentes': true,
};

const _propriete = {'id': 4, 'nom': 'resi', 'couleur_hex': '#ff0000'};

const _ligne = {
  'id': 12,
  'salle_id': 1,
  'type': 'voie',
  'cotation': '6b+',
  'couleur': 'Bleu',
  'couleur_hex': '#1e88e5',
  'style': 'dévers',
  'propriete_id': 4,
  'propriete': _propriete,
  'secteur': 'Mur principal',
  'relais': 7,
  'en_tete': true,
  'nom': 'La traversée',
  'ouvreur': 'Sarah',
  'date_creation': '2026-12-19',
  'statut': 'actif',
  'date_demontage': null,
  'nouvelle': true,
};

const _utilisateur = {
  'id': 8,
  'email': 'lea@example.com',
  'nom_utilisateur': 'lea_d',
  'nom': 'Dupont',
  'prenom': 'Léa',
  'genre': 'F',
  'langue': 'fr',
  'date_inscription': '2026-08-15',
  'salle_favorite_id': 3,
};

const _grimpe = {
  'id': 204,
  'seance_id': 31,
  'ligne_id': 12,
  'montee': 5,
  'top': 4,
  'flash': true,
  'montee_tete': 3,
  'top_tete': 2,
  'flash_tete': false,
};

final _seance = {
  'id': 31,
  'salle_id': 1,
  'date': '2026-12-20',
  'nb_grimpes': 2,
  'cree_le': '2026-12-20T18:02:11+01:00',
  'modifie_le': '2026-12-21T09:30:00+01:00',
  'grimpes': [
    _grimpe,
    {..._grimpe, 'id': 205, 'ligne_id': 40},
  ],
};

const _contest = {
  'id': 14,
  'nom': 'Contest de Noël',
  'description_courte': '6 blocs, 5 essais max par bloc',
  'description': 'Règlement complet',
  'type': 'bloc',
  'statut': 'en_cours',
  'id_salles': [1, 2],
  'date_debut': '2026-12-20',
  'date_fin': '2026-12-27',
  'cotation_min': '5a',
  'cotation_max': '7a',
  'id_lignes': [3, 5, 9],
  'payant': true,
  'par_equipe': false,
  'avec_zone': true,
  'avec_degaines': false,
  'masquer_cotations': true,
  'max_participants': 50,
  'nb_participants': 4,
};

const _participation = {
  'id_contest': 14,
  'id_user': 8,
  'pseudo': 'lea_d',
  'id_salle': 1,
  'statut': 'valide',
  'date_inscription': '2026-12-20T18:02:11+01:00',
};

const _topContest = {
  'id_contest': 14,
  'id_user': 8,
  'pseudo': 'lea_d',
  'id_salle': 1,
  'id_ligne': 3,
  'top': false,
  'zone': true,
  'degaines': 6,
  'date': '2026-12-20T18:02:11+01:00',
};

const _classement = {
  'type': 'voie',
  'date': '2026-12-23',
  'rang': 2,
  'id_user': 17,
  'pseudo': 'Lorraine',
  'id_salle': 10,
  'score': 1681,
  'top': 80,
  'cotation_max': '7c+',
  'en_progression': true,
};


Map<String, dynamic> _reponse(
  Map<String, Object?> exemple, [
  Map<String, Object?> modifications = const {},
]) =>
    jsonDecode(jsonEncode({...exemple, ...modifications}));

Ligne _lireLigne([Map<String, Object?> modifications = const {}]) {
  final json = _reponse(_ligne, modifications);
  return Ligne.fromJson(json, propriete: Propriete.fromJson(json['propriete']));
}

Matcher _instant(DateTime attendu) =>
    isA<DateTime>().having((d) => d.toUtc(), 'instant en UTC', attendu.toUtc());

void main() {
  group('Salle', () {
    test('lit tous les champs', () {
      final dynamic salle = Salle.fromJson(_reponse(_salle));

      expect(salle.id, 1);
      expect(salle.nom, 'Montaudran');
      expect(salle.ville, 'Toulouse');
      expect(salle.pays, 'FR');
      expect(
          salle.image, 'http://localhost:8000/uploads/salles/montaudran.jpg');
      expect(salle.plan, 'http://localhost:8000/uploads/plans/montaudran.svg');
      expect(salle.masquerCotationsRecentes, isTrue);
    });

    test('accepte une salle sans ville, pays, image ni plan', () {
      final dynamic salle = Salle.fromJson(_reponse(_salle, {
        'ville': null,
        'pays': null,
        'image': null,
        'plan': null,
      }));

      expect(salle.ville, isNull);
      expect(salle.pays, isNull);
      expect(salle.image, isNull);
      expect(salle.plan, isNull);
    });
  });

  group('Propriete', () {
    test('lit tous les champs', () {
      final propriete = Propriete.fromJson(_reponse(_propriete));

      expect(propriete.id, 4);
      expect(propriete.nom, 'resi');
      expect(propriete.couleurHex, '#ff0000');
    });
  });

  group('Ligne', () {
    test('lit les champs de base', () {
      final ligne = _lireLigne();

      expect(ligne.id, 12);
      expect(ligne.salleId, 1);
      expect(ligne.typeLigne, TypeLigne.voie);
      expect(ligne.cotation, '6b+');
      expect(ligne.couleur, 'Bleu');
      expect(ligne.style, 'dévers');
      expect(ligne.proprieteId, 4);
      expect(ligne.propriete.nom, 'resi');
      expect(ligne.secteur, 'Mur principal');
      expect(ligne.relais, 7);
      expect(ligne.enTete, isTrue);
      expect(ligne.dateCreation, DateTime(2026, 12, 19));
    });

    test("lit le nom, l'ouvreur, la couleur hexadécimale et la nouveauté", () {
      final dynamic ligne = _lireLigne();

      expect(ligne.nom, 'La traversée');
      expect(ligne.ouvreur, 'Sarah');
      expect(ligne.couleurHex, '#1e88e5');
      expect(ligne.nouvelle, isTrue);
    });

    test("lit le statut d'une ligne active", () {
      final dynamic ligne = _lireLigne();

      expect(ligne.statut, StatutLigne.active);
      expect(ligne.dateDemontage, isNull);
    });

    test("lit le statut et la date d'une ligne démontée", () {
      final dynamic ligne = _lireLigne({
        'statut': 'demonte',
        'date_demontage': '2027-01-15',
      });

      expect(ligne.statut, StatutLigne.demontee);
      expect(ligne.dateDemontage, DateTime(2027, 1, 15));
    });

    test('accepte une cotation masquée par la salle', () {
      final dynamic ligne = _lireLigne({'cotation': null});

      expect(ligne.cotation, isNull);
    });

    // Un test par champ : sinon le premier échec cacherait les suivants
    final lectures = <String, Object? Function(dynamic ligne)>{
      'couleur': (ligne) => ligne.couleur,
      'couleur_hex': (ligne) => ligne.couleurHex,
      'style': (ligne) => ligne.style,
      'secteur': (ligne) => ligne.secteur,
      'relais': (ligne) => ligne.relais,
      'nom': (ligne) => ligne.nom,
      'ouvreur': (ligne) => ligne.ouvreur,
    };
    lectures.forEach((champ, lire) {
      test('accepte une ligne sans $champ', () {
        expect(lire(_lireLigne({champ: null})), isNull);
      });
    });

    test('un bloc est placé sur le plan par son secteur', () {
      final bloc = _lireLigne({'type': 'bloc', 'en_tete': false});

      expect(bloc.typeLigne, TypeLigne.bloc);
      expect(bloc.enTete, isFalse);
      expect(bloc.zoneId, 'S7');
    });
  });

  group('User', () {
    test('lit tous les champs', () {
      final user = User.fromJson(_reponse(_utilisateur));

      expect(user.id, 8);
      expect(user.email, 'lea@example.com');
      expect(user.nomUtilisateur, 'lea_d');
      expect(user.nom, 'Dupont');
      expect(user.prenom, 'Léa');
      expect(user.genre, 'F');
      expect(user.langue, 'fr');
      expect(user.dateInscription, DateTime(2026, 8, 15));
      expect(user.salleFavoriteId, 3);
    });

    test('accepte un profil incomplet, comme après une inscription', () {
      final user = User.fromJson(_reponse(_utilisateur, {
        'nom': null,
        'prenom': null,
        'genre': null,
        'salle_favorite_id': null,
      }));

      expect(user.nom, isNull);
      expect(user.prenom, isNull);
      expect(user.genre, isNull);
      expect(user.salleFavoriteId, isNull);
    });
  });

  group('Grimpe', () {
    test('lit les identifiants et les essais en moulinette', () {
      final grimpe = Grimpe.fromJson(_reponse(_grimpe));

      expect(grimpe.idGrimpe, 204);
      expect(grimpe.idSeance, 31);
      expect(grimpe.idLigne, 12);
      expect(grimpe.montee, 5);
      expect(grimpe.top, 4);
      expect(grimpe.flash, isTrue);
    });

    test('lit les essais en tête', () {
      final dynamic grimpe = Grimpe.fromJson(_reponse(_grimpe));

      expect(grimpe.monteeTete, 3);
      expect(grimpe.topTete, 2);
      expect(grimpe.flashTete, isFalse);
    });

    test('ne confond pas flash et flash en tête', () {
      final dynamic grimpe = Grimpe.fromJson(
          _reponse(_grimpe, {'flash': false, 'flash_tete': true}));

      expect(grimpe.flash, isFalse);
      expect(grimpe.flashTete, isTrue);
    });
  });

  group('GrimpeSaisie', () {
    test("n'envoie pas les champs « tête » non renseignés", () {
      final saisie = GrimpeSaisie(ligneId: 12, montee: 2, top: 1);

      expect(saisie.toJson(),
          {'ligne_id': 12, 'montee': 2, 'top': 1, 'flash': false});
    });

    test('envoie les champs « tête » renseignés, même à zéro ou false', () {
      final saisie = GrimpeSaisie(
        ligneId: 12,
        montee: 2,
        top: 1,
        flash: true,
        monteeTete: 1,
        topTete: 0,
        flashTete: false,
      );

      expect(saisie.toJson(), {
        'ligne_id': 12,
        'montee': 2,
        'top': 1,
        'flash': true,
        'montee_tete': 1,
        'top_tete': 0,
        'flash_tete': false,
      });
    });
  });

  group('Seance', () {
    test('lit tous les champs', () {
      final dynamic seance = Seance.fromJson(_reponse(_seance));

      expect(seance.idSeance, 31);
      expect(seance.salleId, 1);
      expect(seance.date, DateTime(2026, 12, 20));
      expect(seance.nbGrimpes, 2);
      expect(seance.creeLe, _instant(DateTime.utc(2026, 12, 20, 17, 2, 11)));
      expect(seance.modifieLe, _instant(DateTime.utc(2026, 12, 21, 8, 30)));
    });

    test('lit ses grimpes', () {
      final dynamic seance = Seance.fromJson(_reponse(_seance));

      expect(seance.grimpes, isA<List<Grimpe>>());
      expect(
          [for (final grimpe in seance.grimpes!) grimpe.idGrimpe], [204, 205]);
      expect([for (final grimpe in seance.grimpes!) grimpe.idLigne], [12, 40]);
    });

    test('une séance vide a une liste de grimpes vide', () {
      final dynamic seance =
          Seance.fromJson(_reponse(_seance, {'nb_grimpes': 0, 'grimpes': []}));

      expect(seance.grimpes, isEmpty);
    });

    // GET /seances?grimpes=0 : null (non chargées) et non [] (aucune grimpe)
    test('les grimpes sont null si elles ne sont pas dans la réponse', () {
      final dynamic seance =
          Seance.fromJson(_reponse(_seance)..remove('grimpes'));

      expect(seance.grimpes, isNull);
      expect(seance.nbGrimpes, 2);
    });
  });

  group('Suivi', () {
    test('lit tous les champs', () {
      final dynamic suivi = Suivi.fromJson(
          _reponse({'id_salle': 3, 'cree_le': '2026-12-20T18:02:11+01:00'}));

      expect(suivi.idSalle, 3);
      expect(suivi.creeLe, _instant(DateTime.utc(2026, 12, 20, 17, 2, 11)));
    });
  });

  group('Progression', () {
    test('lit la progression en voie et en bloc', () {
      final progression = ProgressionSalle.fromJson(_reponse({
        'salle_id': 1,
        'voie': {'reussies': 12, 'total': 75},
        'bloc': {'reussies': 4, 'total': 35},
      }));

      expect(progression.salleId, 1);
      expect(progression.de(TypeLigne.voie).reussies, 12);
      expect(progression.de(TypeLigne.voie).total, 75);
      expect(progression.de(TypeLigne.bloc).reussies, 4);
      expect(progression.de(TypeLigne.bloc).total, 35);
    });

    test('calcule le taux, sans diviser par zéro', () {
      expect(const Progression(reussies: 3, total: 4).taux, 0.75);
      expect(Progression.aucune.taux, 0);
    });
  });

  group('LigneCarnet', () {
    const carnet = {
      'ligne': _ligne,
      'nb_seances': 2,
      'montees': 6,
      'tops': 5,
      'flash': true,
      'montees_tete': 4,
      'tops_tete': 3,
      'flash_tete': false,
      'reussie': true,
      'premiere_date': '2026-11-02',
      'derniere_date': '2026-12-20',
    };

    test('lit la ligne et ses statistiques', () {
      final ligneCarnet = LigneCarnet.fromJson(_reponse(carnet));

      expect(ligneCarnet.ligne.id, 12);
      expect(ligneCarnet.ligne.propriete.id, 4);
      expect(ligneCarnet.nbSeances, 2);
      expect(ligneCarnet.montees, 6);
      expect(ligneCarnet.tops, 5);
      expect(ligneCarnet.flash, isTrue);
      expect(ligneCarnet.monteesTete, 4);
      expect(ligneCarnet.topsTete, 3);
      expect(ligneCarnet.flashTete, isFalse);
      expect(ligneCarnet.reussie, isTrue);
      expect(ligneCarnet.premiereDate, DateTime(2026, 11, 2));
      expect(ligneCarnet.derniereDate, DateTime(2026, 12, 20));
    });
  });

  group('Contest', () {
    test('lit les champs de base', () {
      final contest = Contest.fromJson(_reponse(_contest));

      expect(contest.id, 14);
      expect(contest.nom, 'Contest de Noël');
      expect(contest.description, 'Règlement complet');
      expect(contest.type, TypeLigne.bloc);
      expect(contest.idSalles, [1, 2]);
      expect(contest.dateDebut, DateTime(2026, 12, 20));
      expect(contest.dateFin, DateTime(2026, 12, 27));
      expect(contest.cotationMin, '5a');
      expect(contest.cotationMax, '7a');
      expect(contest.idLignes, [3, 5, 9]);
      expect(contest.payant, isTrue);
    });

    test('lit la description courte, les options et les participants', () {
      final dynamic contest = Contest.fromJson(_reponse(_contest));

      expect(contest.descriptionCourte, '6 blocs, 5 essais max par bloc');
      expect(contest.parEquipe, isFalse);
      expect(contest.avecZone, isTrue);
      expect(contest.avecDegaines, isFalse);
      expect(contest.masquerCotations, isTrue);
      expect(contest.maxParticipants, 50);
      expect(contest.nbParticipants, 4);
    });

    const statuts = {
      'permanent': StatutContest.permanent,
      'a_venir': StatutContest.aVenir,
      'en_cours': StatutContest.enCours,
      'termine': StatutContest.termine,
    };
    statuts.forEach((valeur, attendu) {
      test('lit le statut $valeur', () {
        final dynamic contest =
            Contest.fromJson(_reponse(_contest, {'statut': valeur}));

        expect(contest.statut, attendu);
      });
    });

    test('accepte un contest permanent sans aucun champ facultatif', () {
      final dynamic contest = Contest.fromJson(_reponse(_contest, {
        'description_courte': null,
        'description': null,
        'statut': 'permanent',
        'id_salles': [],
        'date_debut': null,
        'date_fin': null,
        'cotation_min': null,
        'cotation_max': null,
        'id_lignes': [],
        'max_participants': null,
      }));

      expect(contest.permanent, isTrue);
      expect(contest.description, isNull);
      expect(contest.descriptionCourte, isNull);
      expect(contest.dateDebut, isNull);
      expect(contest.cotationMin, isNull);
      expect(contest.cotationMax, isNull);
      expect(contest.maxParticipants, isNull);
      expect(contest.idLignes, isEmpty);
    });

    test('est en cours du premier au dernier jour inclus', () {
      final contest = Contest.fromJson(_reponse(_contest));

      expect(contest.enCours(DateTime(2026, 12, 19, 23, 59)), isFalse);
      expect(contest.enCours(DateTime(2026, 12, 20)), isTrue);
      expect(contest.enCours(DateTime(2026, 12, 27, 23, 59)), isTrue);
      expect(contest.termine(DateTime(2026, 12, 27, 23, 59)), isFalse);
      expect(contest.enCours(DateTime(2026, 12, 28)), isFalse);
      expect(contest.termine(DateTime(2026, 12, 28)), isTrue);
    });

    test('sans salle précisée, il est proposé partout', () {
      final limite = Contest.fromJson(_reponse(_contest));
      final partout = Contest.fromJson(_reponse(_contest, {'id_salles': []}));

      expect(limite.dansSalle(2), isTrue);
      expect(limite.dansSalle(3), isFalse);
      expect(partout.dansSalle(3), isTrue);
    });
  });

  group('Participation', () {
    test('lit les champs de base', () {
      final participation = Participation.fromJson(_reponse(_participation));

      expect(participation.idContest, 14);
      expect(participation.idUser, 8);
      expect(participation.idSalle, 1);
    });

    test("lit le pseudo et la date d'inscription", () {
      final dynamic participation =
          Participation.fromJson(_reponse(_participation));

      expect(participation.pseudo, 'lea_d');
      expect(participation.dateInscription,
          _instant(DateTime.utc(2026, 12, 20, 17, 2, 11)));
    });

    const statuts = {
      'valide': StatutParticipation.valide,
      'en_attente': StatutParticipation.enAttente,
      'refuse': StatutParticipation.refuse,
    };
    statuts.forEach((valeur, attendu) {
      test('lit le statut $valeur', () {
        final participation = Participation.fromJson(
            _reponse(_participation, {'statut': valeur}));

        expect(participation.statut, attendu);
        expect(participation.validee, valeur == 'valide');
        expect(participation.refusee, valeur == 'refuse');
      });
    });
  });

  group('TopContest', () {
    test('lit les identifiants', () {
      final top = TopContest.fromJson(_reponse(_topContest));

      expect(top.idContest, 14);
      expect(top.idUser, 8);
      expect(top.idSalle, 1);
      expect(top.idLigne, 3);
    });

    test('distingue une zone atteinte sans top', () {
      final dynamic top = TopContest.fromJson(_reponse(_topContest));

      expect(top.top, isFalse);
      expect(top.zone, isTrue);
    });

    test('lit le pseudo, les dégaines et la date', () {
      final dynamic top = TopContest.fromJson(_reponse(_topContest));

      expect(top.pseudo, 'lea_d');
      expect(top.degaines, 6);
      expect(top.date, _instant(DateTime.utc(2026, 12, 20, 17, 2, 11)));
    });

    test('accepte un résultat sans dégaines', () {
      final dynamic top =
          TopContest.fromJson(_reponse(_topContest, {'degaines': null}));

      expect(top.degaines, isNull);
    });
  });

  group('Classement', () {
    test('lit les champs de base', () {
      final classement = Classement.fromJson(_reponse(_classement));

      expect(classement.type, TypeLigne.voie);
      expect(classement.date, DateTime(2026, 12, 23));
      expect(classement.rang, 2);
      expect(classement.pseudo, 'Lorraine');
      expect(classement.idSalle, 10);
      expect(classement.score, 1681);
      expect(classement.top, 80);
      expect(classement.cotationMax, '7c+');
      expect(classement.enProgression, isTrue);
    });

    test("lit l'identifiant du grimpeur", () {
      final dynamic classement = Classement.fromJson(_reponse(_classement));

      expect(classement.idUser, 17);
    });

    test('accepte un grimpeur sans salle', () {
      final dynamic classement =
          Classement.fromJson(_reponse(_classement, {'id_salle': null}));

      expect(classement.idSalle, isNull);
    });

    test('accepte un grimpeur sans cotation maximale', () {
      final dynamic classement =
          Classement.fromJson(_reponse(_classement, {'cotation_max': null}));

      expect(classement.cotationMax, isNull);
    });
  });

  group('Cotation', () {
    test('ordonne les cotations par difficulté', () {
      const croissantes = ['5c+', '6a', '6a+', '6b', '6c+', '7a'];
      final niveaux = croissantes.map(niveauCotation).toList();

      expect(niveaux, [...niveaux]..sort());
      expect(niveaux.toSet(), hasLength(croissantes.length));
    });

    test('ignore la casse et refuse une cotation inconnue', () {
      expect(niveauCotation('6A+'), niveauCotation('6a+'));
      expect(niveauCotation('jaune'), -1);
    });

    test('trouve la cotation maximale', () {
      expect(cotationMax(['6a+', '7a', '6c']), '7a');
      expect(cotationMax([]), isNull);
    });
  });

  group('Statistiques de salle', () {
    test('sépare les lignes en tête et en moulinette', () {
      const stat = StatCotation(cotation: '6a', total: 10, enTete: 4);

      expect(stat.moulinette, 6);
    });

    test('arrondit le pourcentage, sans diviser par zéro', () {
      expect(
          const Repartition(nom: 'dalle', nombre: 2, total: 3).pourcentage, 67);
      expect(
          const Repartition(nom: 'dalle', nombre: 0, total: 0).pourcentage, 0);
    });
  });
}
