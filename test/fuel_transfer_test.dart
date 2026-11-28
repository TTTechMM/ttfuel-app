import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fuel_tanks_test.dart' show openTankMenu, TankLoads;
import 'stations_test.dart' show openHlaing, stationsApi;
import 'support/harness.dart';

Map<String, Object?> _tank(
  int id,
  String name,
  String fuelType,
  String capacity,
  String currentAmount,
) => {
  'id': id,
  'name': name,
  'fuelType': fuelType,
  'capacity': capacity,
  'currentAmount': currentAmount,
  'currentCost': '0.00',
  'fuelPumps': <Object?>[],
};

/// Hlaing Station with three Octane 92 tanks and one Diesel tank. Tank A
/// holds 1,250.5 L; Tank C has room for it, Tank D (500 L free) hasn't.
Map<String, Object?> transferStationJson({
  String a = '1250.50',
  String c = '0.00',
}) => envelope({
  'id': 1,
  'companyId': 7,
  'name': 'Hlaing Station',
  'phone': null,
  'address': null,
  'fuelTanks': [
    _tank(11, 'Tank A', 'octane92', '5000.00', a),
    _tank(12, 'Tank B', 'diesel', '8000.00', '300.00'),
    _tank(13, 'Tank C', 'octane92', '3000.00', c),
    _tank(14, 'Tank D', 'octane92', '5000.00', '4500.00'),
  ],
});

Finder _inDialog(Finder finder) =>
    find.descendant(of: find.byType(Dialog), matching: finder);

Future<void> openTransfer(WidgetTester tester, String tank) async {
  await openTankMenu(tester, tank);
  await tester.tap(find.text('Transfer fuel'));
  await tester.pumpAndSettle();
}

Future<void> pickTarget(WidgetTester tester, String tank) async {
  await tester.tap(_inDialog(find.text(tank)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Transfer fuel is offered only on a tank holding fuel with a same-type '
    'tank beside it',
    (tester) async {
      final api = stationsApi()
        ..on('GET', '/stations/1', 200, transferStationJson());
      await openHlaing(tester, api);

      // Tank A holds fuel, and C and D take Octane 92 too.
      await openTankMenu(tester, 'Tank A');
      expect(find.text('Transfer fuel'), findsOneWidget);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      // Tank B holds Diesel, but no other tank does.
      await openTankMenu(tester, 'Tank B');
      expect(find.text('Transfer fuel'), findsNothing);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      // Tank C is empty.
      await openTankMenu(tester, 'Tank C');
      expect(find.text('Transfer fuel'), findsNothing);
    },
  );

  testWidgets(
    'the picker lists the other same-type tanks with their free space, '
    'disabling those without room',
    (tester) async {
      final api = stationsApi()
        ..on('GET', '/stations/1', 200, transferStationJson());
      await openHlaing(tester, api);
      await openTransfer(tester, 'Tank A');

      expect(_inDialog(find.text('Tank A · 1,250.5 L')), findsOneWidget);
      expect(_inDialog(find.text('Tank B')), findsNothing);
      final c = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'Tank C'),
      );
      expect(c.enabled, isTrue);
      expect(_inDialog(find.text('3,000 L free')), findsOneWidget);
      final d = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'Tank D'),
      );
      expect(d.enabled, isFalse);
      expect(
        _inDialog(find.text('500 L free · Not enough space')),
        findsOneWidget,
      );

      await pickTarget(tester, 'Tank D');
      expect(find.textContaining('Move all'), findsNothing);
    },
  );

  testWidgets(
    'confirming moves the whole tank, then station detail and Home stock '
    'reload',
    (tester) async {
      final api = stationsApi()
        ..on('GET', '/stations/1', 200, transferStationJson())
        ..on('POST', '/fuel-tanks/11/transfer', 200, envelope(null));
      await openHlaing(tester, api);
      await openTransfer(tester, 'Tank A');
      await pickTarget(tester, 'Tank C');

      expect(
        find.text('Move all 1,250.5 L from Tank A to Tank C?'),
        findsOneWidget,
      );
      api.on(
        'GET',
        '/stations/1',
        200,
        transferStationJson(a: '0.00', c: '1250.50'),
      );
      final loads = TankLoads(api);
      await tester.tap(find.text('Transfer'));
      await tester.pumpAndSettle();

      expect(api.sent('POST', '/fuel-tanks/11/transfer').single.data, {
        'targetFuelTankId': 13,
      });
      expect(find.text('Fuel transferred.'), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('0 L / 5,000 L'), findsOneWidget);
      expect(find.text('1,250.5 L / 3,000 L'), findsOneWidget);
      await loads.expectAllReloaded(tester);
    },
  );

  testWidgets('cancelling the confirmation sends nothing', (tester) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, transferStationJson());
    await openHlaing(tester, api);
    await openTransfer(tester, 'Tank A');
    await pickTarget(tester, 'Tank C');

    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();

    expect(api.sent('POST', '/fuel-tanks/11/transfer'), isEmpty);
    expect(_inDialog(find.text('Tank C')), findsOneWidget);
  });

  testWidgets(
    'a refusal shows the server\'s message under the picker and changes '
    'nothing',
    (tester) async {
      const reason =
          'The selected fuel tank has only 1,000.25 L of free space, but '
          '1,250.50 L must be moved.';
      final api = stationsApi()
        ..on('GET', '/stations/1', 200, transferStationJson())
        ..on('POST', '/fuel-tanks/11/transfer', 400, {
          'message': 'Validation failed.',
          'errors': {
            'targetFuelTankId': [reason],
          },
        });
      await openHlaing(tester, api);
      final detailLoads = api.sent('GET', '/stations/1').length;
      await openTransfer(tester, 'Tank A');
      await pickTarget(tester, 'Tank C');
      await tester.tap(find.text('Transfer'));
      await tester.pumpAndSettle();

      expect(_inDialog(find.text(reason)), findsOneWidget);
      expect(_inDialog(find.text('Tank C')), findsOneWidget);
      expect(find.text('Fuel transferred.'), findsNothing);
      expect(api.sent('GET', '/stations/1'), hasLength(detailLoads));
    },
  );

  testWidgets(
    'a refused delete of a tank holding fuel offers Transfer fuel for it',
    (tester) async {
      final api = stationsApi()
        ..on('GET', '/stations/1', 200, transferStationJson())
        ..on('DELETE', '/fuel-tanks/11', 400, {
          'message': 'Validation failed.',
          'errors': {
            'fuel_tank': [
              'This fuel tank still holds 1,250.50 L. Transfer its fuel to '
                  'another tank before deleting it.',
            ],
          },
        })
        ..on('POST', '/fuel-tanks/11/transfer', 200, envelope(null));
      await openHlaing(tester, api);
      await openTankMenu(tester, 'Tank A');
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(_inDialog(find.text('Delete')));
      await tester.pumpAndSettle();

      await tester.tap(_inDialog(find.text('Transfer fuel')));
      await tester.pumpAndSettle();
      expect(_inDialog(find.text('Tank A · 1,250.5 L')), findsOneWidget);
      await pickTarget(tester, 'Tank C');
      await tester.tap(find.text('Transfer'));
      await tester.pumpAndSettle();

      expect(api.sent('POST', '/fuel-tanks/11/transfer').single.data, {
        'targetFuelTankId': 13,
      });
      expect(find.text('Fuel transferred.'), findsOneWidget);
    },
  );

  testWidgets('a manager never sees Transfer fuel', (tester) async {
    final api = stationsApi()
      ..on('GET', '/auth/me', 200, meJson(role: 'manager'))
      ..on('GET', '/stations/1', 200, transferStationJson());
    await openHlaing(tester, api);

    expect(find.text('Tank A'), findsWidgets);
    expect(find.text('Transfer fuel'), findsNothing);
    expect(find.byTooltip('Fuel tank actions'), findsNothing);
  });
}
