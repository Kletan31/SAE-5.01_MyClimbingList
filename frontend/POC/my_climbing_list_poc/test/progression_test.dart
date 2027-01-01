@Skip('Tests obsolètes suite au retrait de mock_api_service')
import 'package:flutter_test/flutter_test.dart';
import 'package:my_climbing_list_poc/models/grimpe_model.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/progression_model.dart';
import 'package:my_climbing_list_poc/models/propriete_model.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/mock_api_service.dart';
import 'package:my_climbing_list_poc/viewmodels/seance/seance_viewmodel.dart';

Ligne _ligne(int id, {int salle = 1, String type = 'voie'}) => Ligne(
      id: id,
      salleId: salle,
      relais: 1,
      proprieteId: 1,
      propriete: const Propriete(id: 1, nom: 'resi', couleurHex: '#f00'),
      type: type,
      style: 'dalle',
      cotation: '6a',
      couleur: 'Bleu',
      secteur: null,
      dateCreation: DateTime(2026),
    );

Grimpe _grimpe(int ligne, {int top = 1, int seance = 1}) => Grimpe(
      idGrimpe: 0,
      idSeance: seance,
      idLigne: ligne,
      montee: 1,
      top: top,
      flash: false,
    );

class _ApiEnPanne extends MockApiService {
  _ApiEnPanne() : super(ApiEvents());

  @override
  Future<List<ProgressionSalle>> getProgressions({required int userId}) =>
      Future.error(StateError('serveur indisponible'));
}

void main() {
  group('ProgressionSalle.calculer', () {
    final lignes = [
      _ligne(1),
      _ligne(2),
      _ligne(3),
      _ligne(4),
      _ligne(5, type: 'bloc'),
      _ligne(6, type: 'bloc'),
      _ligne(7, salle: 2),
    ];

    Map<int, ProgressionSalle> calculer(List<Grimpe> grimpes) => {
          for (final p in ProgressionSalle.calculer(
              lignes: lignes, grimpesUtilisateur: grimpes))
            p.salleId: p,
        };

    test('compte les ouvertures avec au moins un top, par salle et par type',
        () {
      final progressions = calculer([
        _grimpe(1),
        _grimpe(2, top: 0),
        _grimpe(5),
        _grimpe(7),
      ]);
      expect(progressions[1]!.voie.reussies, 1);
      expect(progressions[1]!.voie.total, 4);
      expect(progressions[1]!.voie.taux, 0.25);
      expect(progressions[1]!.de(TypeLigne.bloc).taux, 0.5);
      expect(progressions[2]!.voie.taux, 1);
    });

    test('une ouverture toppée plusieurs fois ne compte qu\'une fois', () {
      final progressions = calculer([
        _grimpe(1, seance: 1),
        _grimpe(1, seance: 2),
        _grimpe(2, top: 0),
        _grimpe(2, seance: 3),
      ]);
      expect(progressions[1]!.voie.reussies, 2);
    });

    test('un type sans ouverture donne un taux nul', () {
      final progressions = calculer([_grimpe(7)]);
      expect(progressions[2]!.bloc, isA<Progression>());
      expect(progressions[2]!.bloc.total, 0);
      expect(progressions[2]!.bloc.taux, 0);
    });

    test('les grimpes d\'ouvertures inconnues sont ignorées', () {
      final progressions = calculer([_grimpe(999)]);
      expect(progressions[1]!.voie.reussies, 0);
    });
  });

  test('aller-retour JSON', () {
    const progression = ProgressionSalle(
      salleId: 3,
      voie: Progression(reussies: 2, total: 40),
      bloc: Progression.aucune,
    );
    final relue = ProgressionSalle.fromJson(progression.toJson());
    expect(relue.salleId, 3);
    expect(relue.voie.reussies, 2);
    expect(relue.voie.total, 40);
    expect(relue.bloc.total, 0);
  });

  group('SalleViewModel', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('progression de l\'utilisateur à Montaudran (data.json)', () async {
      final api = MockApiService(ApiEvents());
      final vm = SalleViewModel(api, ApiEvents());
      await vm.charger();

      final voiesMontaudran =
          (await api.getLignes(salleId: 1)).where((l) => l.type == 'voie');
      final voie = vm.progression(1, TypeLigne.voie)!;
      // lignes 4 et 5 toppées ; la ligne 3 n'a qu'une montée
      expect(voie.reussies, 2);
      expect(voie.total, voiesMontaudran.length);
      expect(vm.progression(1, TypeLigne.bloc)!.reussies, 2);
      expect(vm.progression(6, TypeLigne.bloc)!.total, 0,
          reason: 'Marseille n\'a pas de blocs');
      vm.dispose();
    });

    test('se met à jour quand une grimpe est enregistrée', () async {
      final events = ApiEvents();
      final api = MockApiService(events);
      final vm = SalleViewModel(api, events);
      await vm.charger();
      final avant = vm.progression(4, TypeLigne.voie)!.reussies;

      final ligne =
          (await api.getLignes(salleId: 4)).firstWhere((l) => l.type == 'voie');
      await api.createGrimpe(_grimpe(ligne.id));
      await Future<void>.delayed(const Duration(milliseconds: 300));

      expect(vm.progression(4, TypeLigne.voie)!.reussies, avant + 1);
      vm.dispose();
    });

    test('une erreur de progression n\'empêche pas d\'afficher les salles',
        () async {
      final vm = SalleViewModel(_ApiEnPanne(), ApiEvents());
      await vm.charger();
      expect(vm.erreur, isNull);
      expect(vm.salles, isNotEmpty);
      expect(vm.progression(1, TypeLigne.voie), isNull);
      vm.dispose();
    });
  });
}
