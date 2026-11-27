import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'stations_test.dart' show openHlaing, stationDetailJson, stationsApi;
import 'support/harness.dart';

Map<String, Object?> tankJson({
  int id = 13,
  String name = 'Tank C',
  String fuelType = 'octane95',
  String capacity = '3000.00',
  String currentAmount = '0.00',
}) => envelope({
  'id': id,
  'companyId': 7,
  'stationId': 1,
  'name': name,
  'fuelType': fuelType,
  'capacity': capacity,
  'currentAmount': currentAmount,
  'currentCost': '0.00',
  'station': {'id': 1, 'name': 'Hlaing Station'},
  'fuelPumps': <Object?>[],
});

/// The card on station detail for the tank named [name].
Finder tankCard(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(Card));

/// Scrolls [finder] to the middle of the screen, clear of the tab bar.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
}

Future<void> openTankMenu(WidgetTester tester, String name) async {
  final menu = find.descendant(
    of: tankCard(name),
    matching: find.byTooltip('Fuel tank actions'),
  );
  await scrollTo(tester, menu);
  await tester.tap(menu);
  await tester.pumpAndSettle();
}

/// Counts the loads of everything that lists fuel tanks, to check that a
/// change reloads them all.
class TankLoads {
  TankLoads(this.api)
    : _detail = _detailLoads(api),
      _list = _listLoads(api),
      _stock = _stockLoads(api);

  final FakeApi api;
  final int _detail, _list, _stock;

  static int _detailLoads(FakeApi api) => api.sent('GET', '/stations/1').length;
  static Iterable<bool> _stationsIncludes(FakeApi api) => api
      .sent('GET', '/stations')
      .map((r) => r.uri.queryParameters['include'] == 'fuelTanks');
  static int _listLoads(FakeApi api) =>
      _stationsIncludes(api).where((stock) => !stock).length;
  static int _stockLoads(FakeApi api) =>
      _stationsIncludes(api).where((stock) => stock).length;

  /// Station detail has reloaded; going back to the Stations list and then
  /// to Home shows each reloading too.
  Future<void> expectAllReloaded(WidgetTester tester) async {
    expect(_detailLoads(api), greaterThan(_detail));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_listLoads(api), greaterThan(_list));
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(_stockLoads(api), greaterThan(_stock));
  }
}

void main() {
  testWidgets('an owner adds a fuel tank, which starts empty', (tester) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson())
      ..on('POST', '/fuel-tanks', 201, tankJson());
    await openHlaing(tester, api);

    await scrollTo(tester, find.text('Add fuel tank'));
    await tester.tap(find.text('Add fuel tank'));
    await tester.pumpAndSettle();

    expect(find.textContaining('changed later'), findsNothing);
    await tester.enterText(fieldLabelled('Name'), 'Tank C');
    await tester.tap(find.text('Fuel type'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Octane 95').last);
    await tester.pumpAndSettle();
    await tester.enterText(fieldLabelled('Capacity (L)'), '3000');
    final loads = TankLoads(api);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('POST', '/fuel-tanks').single.data, {
      'stationId': 1,
      'name': 'Tank C',
      'fuelType': 'octane95',
      'capacity': '3000',
    });
    expect(find.text('Fuel tank added.'), findsOneWidget);
    // Back on station detail.
    expect(find.text('Add fuel tank'), findsOneWidget);
    await loads.expectAllReloaded(tester);
  });

  testWidgets('a capacity below 0.01 L is refused before sending', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson());
    await openHlaing(tester, api);
    await scrollTo(tester, find.text('Add fuel tank'));
    await tester.tap(find.text('Add fuel tank'));
    await tester.pumpAndSettle();

    await tester.enterText(fieldLabelled('Name'), 'Tank C');
    await tester.enterText(fieldLabelled('Capacity (L)'), '0');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter at least 0.01 L.'), findsOneWidget);
    expect(api.sent('POST', '/fuel-tanks'), isEmpty);
  });

  Future<void> openEditTank(
    WidgetTester tester,
    FakeApi api,
    String name,
  ) async {
    await openHlaing(tester, api);
    await openTankMenu(tester, name);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
  }

  testWidgets('editing a fuel tank sends only the changed fields', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson())
      ..on('PATCH', '/fuel-tanks/12', 200, tankJson(id: 12));
    await openEditTank(tester, api, 'Tank B');

    // An empty tank's fuel type can change.
    expect(find.text('Empty the tank to change its fuel type'), findsNothing);
    await tester.tap(find.text('Diesel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Premium').last);
    await tester.pumpAndSettle();
    await tester.enterText(fieldLabelled('Capacity (L)'), '9000');
    final loads = TankLoads(api);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('PATCH', '/fuel-tanks/12').single.data, {
      'fuelType': 'premium',
      'capacity': '9000',
    });
    expect(find.text('Saved.'), findsOneWidget);
    await loads.expectAllReloaded(tester);
  });

  testWidgets('a tank holding fuel can\'t change its fuel type', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson());
    await openEditTank(tester, api, 'Tank A');

    expect(find.text('Empty the tank to change its fuel type'), findsOneWidget);
    final dropdown = tester.widget<DropdownButton<Object?>>(
      find.byWidgetPredicate((w) => w is DropdownButton),
    );
    expect(dropdown.onChanged, isNull);
  });

  testWidgets(
    'a capacity below what the tank holds shows the server\'s error under it',
    (tester) async {
      const error =
          'The capacity (L) field must be greater than or equal to 1250.50.';
      final api = stationsApi()
        ..on('GET', '/stations/1', 200, stationDetailJson())
        ..on('PATCH', '/fuel-tanks/11', 400, {
          'message': 'Validation failed.',
          'errors': {
            'capacity': [error],
          },
        });
      await openEditTank(tester, api, 'Tank A');

      await tester.enterText(fieldLabelled('Capacity (L)'), '1000');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(api.sent('PATCH', '/fuel-tanks/11').single.data, {
        'capacity': '1000',
      });
      expect(find.text(error), findsOneWidget);
      expect(find.text('Saved.'), findsNothing);
    },
  );

  Future<void> confirmDelete(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('deleting a fuel tank asks first', (tester) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson())
      ..on('DELETE', '/fuel-tanks/12', 200, envelope(null));
    await openHlaing(tester, api);

    await openTankMenu(tester, 'Tank B');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Tank B? This can\'t be undone.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.sent('DELETE', '/fuel-tanks/12'), isEmpty);

    await openTankMenu(tester, 'Tank B');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    final loads = TankLoads(api);
    await confirmDelete(tester);

    expect(api.sent('DELETE', '/fuel-tanks/12'), hasLength(1));
    expect(find.text('Fuel tank deleted.'), findsOneWidget);
    await loads.expectAllReloaded(tester);
  });

  testWidgets('a refused delete shows the server\'s message unchanged', (
    tester,
  ) async {
    const reason =
        'This fuel tank still holds 1,250.50 L. Transfer its fuel to another '
        'tank before deleting it.';
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson())
      ..on('DELETE', '/fuel-tanks/11', 400, {
        'message': 'Validation failed.',
        'errors': {
          'fuel_tank': [reason],
        },
      });
    await openHlaing(tester, api);

    await openTankMenu(tester, 'Tank A');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await confirmDelete(tester);

    expect(find.text(reason), findsOneWidget);
    expect(find.text('Fuel tank deleted.'), findsNothing);
  });

  testWidgets('a manager sees no add, edit or delete for fuel tanks', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/auth/me', 200, meJson(role: 'manager'))
      ..on('GET', '/stations/1', 200, stationDetailJson());
    await openHlaing(tester, api);

    expect(find.text('Tank A'), findsWidgets);
    expect(find.text('Add fuel tank'), findsNothing);
    expect(find.byTooltip('Fuel tank actions'), findsNothing);
  });
}
