@Skip('Tests obsolètes suite au retrait de mock_api_service')
import 'package:flutter_test/flutter_test.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/plan_salle_model.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/mock_api_service.dart';
import 'package:my_climbing_list_poc/viewmodels/seance/seance_detail_viewmodel.dart';

/// Mock dont le plan peut être absent ou en erreur.
class _ApiPlanModifie extends MockApiService {
  final Future<PlanSalle?> Function() plan;
  _ApiPlanModifie(this.plan) : super(ApiEvents());

  @override
  Future<PlanSalle?> getPlanSalle(int salleId) => plan();
}

const _montaudran = 1; // plan 3.svg

Future<SeanceDetailViewModel> _charger(MockApiService api,
    [int salleId = _montaudran]) async {
  final vm = SeanceDetailViewModel(api, salleId);
  await vm.charger();
  expect(vm.erreur, isNull);
  return vm;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Salle avec plan (Montaudran)', () {
    late SeanceDetailViewModel vm;
    setUp(() async => vm = await _charger(MockApiService(ApiEvents())));

    test('charge le plan et sélectionne la première zone', () {
      expect(vm.plan, isNotNull);
      expect(vm.erreurPlan, isNull);
      expect(vm.zonesVisibles, isNotEmpty);
      expect(vm.zoneActive, vm.zonesVisibles.first.id);
    });

    test('seules les zones avec des ouvertures sont visibles', () {
      for (final type in TypeLigne.values) {
        vm.changerType(type);
        final utilisees = vm.lignesFiltrees.map((l) => l.zoneId).toSet();
        expect(vm.zonesVisibles.every((z) => utilisees.contains(z.id)), isTrue);
        expect(vm.zonesVisibles.every((z) => z.type == type), isTrue);
        expect(vm.zonesVisibles.length, lessThan(vm.plan!.zonesDe(type).length),
            reason: 'data.json laisse volontairement des zones vides');
      }
    });

    test('choisir une zone filtre les ouvertures', () {
      vm.choisirZone('R7');
      expect(vm.zoneActive, 'R7');
      expect(vm.lignesDeLaZone, isNotEmpty);
      expect(vm.lignesDeLaZone.every((l) => l.type == 'voie' && l.relais == 7),
          isTrue);
    });

    test('une zone inconnue ou vide est refusée', () {
      final avant = vm.zoneActive;
      vm.choisirZone('R999');
      vm.choisirZone('S1'); // zone de bloc alors que le type courant est voie
      expect(vm.zoneActive, avant);
    });

    test('la sélection est mémorisée par type et entre plan et liste', () {
      vm.choisirZone('R7');
      vm.changerType(TypeLigne.bloc);
      expect(vm.zoneActive, startsWith('S'));
      final secteur = vm.zonesVisibles.last.id;
      vm.choisirZone(secteur);

      vm.changerType(TypeLigne.voie);
      expect(vm.zoneActive, 'R7');
      vm.basculerVue();
      vm.basculerVue();
      expect(vm.zoneActive, 'R7');
      vm.changerType(TypeLigne.bloc);
      expect(vm.zoneActive, secteur);
    });

    test('les ouvertures sans relais sont signalées hors plan', () {
      // ligne 19 de data.json : voie sans relais
      expect(vm.lignesHorsPlan.map((l) => l.id), contains(19));
      vm.changerType(TypeLigne.bloc);
      expect(vm.lignesHorsPlan, isEmpty);
    });
  });

  test('toutes les salles de data.json ont un plan exploitable', () async {
    final api = MockApiService(ApiEvents());
    final salles = await api.getSalles();
    expect(salles.map((s) => s.id).toSet(), hasLength(salles.length),
        reason: 'ids de salles uniques');
    for (final salle in salles) {
      final vm = await _charger(api, salle.id);
      expect(vm.plan, isNotNull, reason: salle.nom);
      expect(vm.erreurPlan, isNull, reason: salle.nom);
      expect(vm.zonesVisibles, isNotEmpty, reason: salle.nom);
    }
  });

  test('sans plan, la vue carte affiche toutes les ouvertures du type',
      () async {
    final vm = await _charger(_ApiPlanModifie(() async => null));
    expect(vm.plan, isNull);
    expect(vm.erreurPlan, isNull);
    expect(vm.zoneActive, isNull);
    expect(vm.lignesDeLaZone, vm.lignesFiltrees);
  });

  test("une erreur de plan n'empêche pas d'afficher la salle", () async {
    final vm = await _charger(
        _ApiPlanModifie(() => Future.error(StateError('Plan introuvable'))));
    expect(vm.erreur, isNull);
    expect(vm.erreurPlan, contains('Plan introuvable'));
    expect(vm.lignesFiltrees, isNotEmpty);
  });
}
