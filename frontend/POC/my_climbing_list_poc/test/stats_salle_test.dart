@Skip('Tests obsolètes suite au retrait de mock_api_service')
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_climbing_list_poc/models/ligne_model.dart';
import 'package:my_climbing_list_poc/models/propriete_model.dart';
import 'package:my_climbing_list_poc/models/salle_model.dart';
import 'package:my_climbing_list_poc/screens/seance/stats_salle_screen.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';
import 'package:my_climbing_list_poc/services/mock_api_service.dart';
import 'package:my_climbing_list_poc/viewmodels/seance/stats_salle_viewmodel.dart';
import 'package:provider/provider.dart';

const _resi = Propriete(id: 1, nom: 'resi', couleurHex: '#ff0000');
const _conti = Propriete(id: 2, nom: 'conti', couleurHex: '#3939ff');

Ligne _ligne(int id, String cotation, String style,
        {String type = 'voie', Propriete p = _conti, bool enTete = false}) =>
    Ligne(
      id: id,
      salleId: 1,
      proprieteId: p.id,
      propriete: p,
      type: type,
      style: style,
      cotation: cotation,
      couleur: 'Bleu',
      secteur: null,
      dateCreation: DateTime(2026),
      enTete: enTete,
    );

class _Api extends MockApiService {
  _Api() : super(ApiEvents());

  @override
  Future<List<Ligne>> getLignes({int? salleId, int? userId}) async => [
        _ligne(1, '4a', 'dalle'),
        _ligne(2, '6a', 'dalle', enTete: true),
        _ligne(3, '6a+', 'toit', p: _resi),
        _ligne(4, '6A', 'vertical', p: _resi),
        _ligne(5, '7A+', 'volume', type: 'bloc'),
      ];
}

void main() {
  late StatsSalleViewModel vm;
  setUp(() async {
    vm = StatsSalleViewModel(_Api(), 1);
    await vm.charger();
  });

  test('regroupe les cotations de 4a à 9c, tête et moulinette', () {
    expect(vm.cotations, hasLength(18));
    expect(vm.cotations.first.cotation, '4a');
    expect(vm.cotations.last.cotation, '9c');
    final sixA = vm.cotations.firstWhere((c) => c.cotation == '6a');
    expect((sixA.total, sixA.enTete, sixA.moulinette), (3, 1, 2));
    expect((vm.total, vm.enTete, vm.moulinette), (4, 1, 3));
  });

  test('les filtres se combinent, s\'annulent et gardent les répartitions', () {
    vm.basculerStyle('dalle');
    expect(vm.total, 2);
    expect(vm.styles.first.pourcentage, 50);
    expect(vm.styles, hasLength(3));
    vm.basculerPropriete('resi');
    expect(vm.total, 0);
    vm.basculerStyle('dalle');
    expect(vm.total, 2);
    vm.changerType(TypeLigne.bloc);
    expect(vm.proprietesActives, isEmpty);
    expect(vm.total, 1);
  });

  test('aucun filtre au départ, plusieurs cochables, tout cocher = tout voir',
      () {
    expect(vm.stylesActifs, isEmpty);
    expect(vm.proprietesActives, isEmpty);
    expect(vm.total, 4);
    vm.basculerStyle('dalle');
    vm.basculerStyle('toit');
    expect(vm.total, 3);
    vm.basculerStyle('vertical');
    vm.basculerPropriete('conti');
    vm.basculerPropriete('resi');
    expect(vm.total, 4);
  });

  testWidgets('l\'écran filtre au toucher et adapte l\'onglet Bloc',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(Provider<ApiService>.value(
      value: _Api(),
      child: MaterialApp(
        home: StatsSalleScreen(
            salle: Salle.fromJson(const {
          'id': 1,
          'nom': 'Montaudran',
          'image': '3.jpg',
          'localisation': 'Toulouse',
        })),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('4 ouvertures disponibles'), findsOneWidget);

    await tester.ensureVisible(find.text('dalle'));
    await tester.tap(find.text('dalle'));
    await tester.pumpAndSettle();
    expect(find.text('2 ouvertures disponibles'), findsOneWidget);

    await tester.ensureVisible(find.text('Bloc'));
    await tester.tap(find.text('Bloc'));
    await tester.pumpAndSettle();
    expect(find.text('1 ouverture disponible'), findsOneWidget);
    expect(find.text('Moulinette'), findsNothing);
    expect(find.text('Tête'), findsNothing);
  });
}
