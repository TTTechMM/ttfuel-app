import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/transactions.dart';

Map<String, Object?> buyJson(int id) => {
  'id': id,
  'transactionType': 'buy',
  'companyId': 7,
  'stationId': 2,
  'fuelTankId': 21,
  'fuelPumpId': null,
  'userId': null,
  'transactedAt': '2026-11-22T10:00:00+06:30',
  'startedAt': null,
  'endedAt': null,
  'literPrice': '3500.00',
  'transportCharge': '0.00',
  'totalLiter': '120.50',
  'totalAmount': '421750.00',
  'note': null,
  'createdAt': '2026-11-22T10:00:00+06:30',
  'updatedAt': '2026-11-22T10:00:00+06:30',
  'deletedAt': null,
  'station': {'id': 2, 'name': 'Mayangone Station'},
  'fuelTank': {'id': 21, 'name': 'Tank M1', 'fuelType': 'diesel'},
  'fuelPump': null,
  'employee': null,
};

/// [transactionsApi] plus Mayangone Station's fuel tanks.
FakeApi recordApi() => transactionsApi()
  ..on(
    'GET',
    '/options/fuel-tanks',
    200,
    envelope([
      {'id': 21, 'name': 'Tank M1'},
      {'id': 22, 'name': 'Tank M2'},
    ]),
  )
  ..on('POST', '/transactions', 201, envelope(buyJson(9)));

Future<void> openBuyForm(WidgetTester tester, FakeApi api) async {
  await openTransactions(tester, api);
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Buy'));
  await tester.pumpAndSettle();
}

/// Fills in a complete buy at Mayangone Station.
Future<void> fillBuy(WidgetTester tester) async {
  await choose(tester, 'Station', 'Mayangone Station');
  await choose(tester, 'Fuel tank', 'Tank M1');
  await tester.enterText(fieldLabelled('Liter price'), '3500');
  await tester.enterText(fieldLabelled('Total liters'), '120.5');
  await tester.pump();
}

void main() {
  testWidgets('records a buy, then the list and Home reload', (tester) async {
    final api = recordApi();
    await openBuyForm(tester, api);

    expect(find.text('New Buy'), findsOneWidget);
    expect(find.text('22 Nov 2026, 10:00 AM'), findsOneWidget);
    await fillBuy(tester);
    expect(api.sent('GET', '/options/fuel-tanks').single.uri.queryParameters, {
      'stationId': '2',
      'pagination': 'false',
    });
    expect(
      tester.widget<TextField>(fieldLabelled('Total amount')).controller!.text,
      '421750',
    );

    final summaryLoads = api.sent('GET', '/transactions/summary').length;
    final stockLoads = api.sent('GET', '/stations').length;
    final profitLoads = api.sent('GET', '/profit/summary').length;
    api.on('GET', '/transactions', 200, pageJson([buyJson(9), sellJson(1)]));
    await save(tester);

    expect(api.sent('POST', '/transactions').single.data, {
      'transactionType': 'buy',
      'stationId': 2,
      'fuelTankId': 21,
      'transactedAt': '2026-11-22T10:00:00+06:30',
      'literPrice': '3500',
      'totalLiter': '120.5',
      'totalAmount': '421750',
      'note': null,
    });
    expect(find.text('Transaction recorded.'), findsOneWidget);
    expect(find.text('Buy · Mayangone Station'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(
      api.sent('GET', '/transactions/summary').length,
      greaterThan(summaryLoads),
    );
    expect(api.sent('GET', '/stations').length, greaterThan(stockLoads));
    expect(api.sent('GET', '/profit/summary').length, greaterThan(profitLoads));
  });

  testWidgets('server field errors show under their fields, input kept', (
    tester,
  ) async {
    const capacity =
        'Total liters cannot exceed the remaining fuel tank capacity of '
        '80.00 L.';
    final api = recordApi()
      ..on('POST', '/transactions', 400, {
        'message': 'Validation failed',
        'errors': {
          'totalLiter': [capacity],
          'note': ['The note field must not contain emoji.'],
        },
      });
    await openBuyForm(tester, api);
    await fillBuy(tester);
    await tester.enterText(fieldLabelled('Note'), 'Delivery');
    await save(tester);

    InputDecorator decoratorOf(String label) => tester.widget(
      find.descendant(
        of: fieldLabelled(label),
        matching: find.byType(InputDecorator),
      ),
    );
    expect(decoratorOf('Total liters').decoration.errorText, capacity);
    expect(
      decoratorOf('Note').decoration.errorText,
      'The note field must not contain emoji.',
    );
    expect(find.text('New Buy'), findsOneWidget);
    expect(find.text('Mayangone Station'), findsOneWidget);
    expect(find.text('Tank M1'), findsOneWidget);
    for (final (label, text) in [
      ('Liter price', '3500'),
      ('Total liters', '120.5'),
      ('Total amount', '421750'),
      ('Note', 'Delivery'),
    ]) {
      expect(
        tester.widget<TextField>(fieldLabelled(label)).controller!.text,
        text,
        reason: label,
      );
    }
  });

  testWidgets('missing fields are flagged without sending anything', (
    tester,
  ) async {
    final api = recordApi();
    await openBuyForm(tester, api);
    await save(tester);

    expect(api.sent('POST', '/transactions'), isEmpty);
    expect(find.text('Required'), findsNWidgets(5));
  });

  testWidgets('a time later today is refused before sending', (tester) async {
    final api = recordApi();
    await openBuyForm(tester, api);
    await fillBuy(tester);

    await tester.tap(find.text('22 Nov 2026, 10:00 AM'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final inPicker = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(inPicker.at(0), '11');
    await tester.enterText(inPicker.at(1), '30');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('22 Nov 2026, 11:30 AM'), findsOneWidget);

    await save(tester);
    expect(api.sent('POST', '/transactions'), isEmpty);
    expect(find.text("Can't be in the future"), findsOneWidget);
  });

  testWidgets('a transport charge is added to each liter and sent', (
    tester,
  ) async {
    final api = recordApi();
    await openBuyForm(tester, api);
    await fillBuy(tester);
    await tester.enterText(fieldLabelled('Transport charge per liter'), '50');
    await tester.pump();

    expect(
      tester.widget<TextField>(fieldLabelled('Total amount')).controller!.text,
      '427775',
    );
    await save(tester);
    final body = api.sent('POST', '/transactions').single.data as Map;
    expect(body['transportCharge'], '50');
    expect(body['totalAmount'], '427775');
  });

  testWidgets('an edited total amount is sent as typed', (tester) async {
    final api = recordApi();
    await openBuyForm(tester, api);
    await fillBuy(tester);
    await tester.enterText(fieldLabelled('Total amount'), '421000');
    await tester.enterText(fieldLabelled('Liter price'), '3600');
    await tester.pump();

    expect(
      tester.widget<TextField>(fieldLabelled('Total amount')).controller!.text,
      '421000',
    );
    await save(tester);
    final body = api.sent('POST', '/transactions').single.data as Map;
    expect(body['totalAmount'], '421000');
    expect(body['literPrice'], '3600');
  });

  testWidgets('the fuel tank waits for a station, and follows it', (
    tester,
  ) async {
    final api = recordApi();
    await openBuyForm(tester, api);

    expect(find.text('Choose a station first'), findsOneWidget);
    expect(api.sent('GET', '/options/fuel-tanks'), isEmpty);

    await choose(tester, 'Station', 'Mayangone Station');
    await choose(tester, 'Fuel tank', 'Tank M2');
    api.on(
      'GET',
      '/options/fuel-tanks',
      200,
      envelope([
        {'id': 11, 'name': 'Tank A'},
      ]),
    );
    await choose(tester, 'Mayangone Station', 'Hlaing Station');

    expect(find.text('Tank M2'), findsNothing);
    expect(api.sent('GET', '/options/fuel-tanks').last.uri.queryParameters, {
      'stationId': '1',
      'pagination': 'false',
    });
    await choose(tester, 'Fuel tank', 'Tank A');
    expect(find.text('Tank A'), findsOneWidget);
  });

  testWidgets('offers a station added since Home loaded', (tester) async {
    final api = recordApi();
    await openTransactions(tester, api);
    api.on(
      'GET',
      '/options/stations',
      200,
      envelope([
        {'id': 1, 'name': 'Hlaing Station'},
        {'id': 2, 'name': 'Mayangone Station'},
        {'id': 3, 'name': 'Thingangyun Station'},
      ]),
    );
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buy'));
    await tester.pumpAndSettle();

    await choose(tester, 'Station', 'Thingangyun Station');

    expect(find.text('Thingangyun Station'), findsOneWidget);
  });

  testWidgets('stations that fail to load say so, and Retry loads them', (
    tester,
  ) async {
    final api = recordApi()..offline('GET', '/options/stations');
    await openBuyForm(tester, api);

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
    api.on('GET', '/options/stations', 200, stationOptionsJson);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsNothing);
    await choose(tester, 'Station', 'Mayangone Station');
    expect(find.text('Mayangone Station'), findsOneWidget);
  });

  testWidgets('"+" offers Buy, Sell and Expense, all recordable', (
    tester,
  ) async {
    await openTransactions(tester, transactionsApi());
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    ListTile choice(String label) => tester.widget<ListTile>(
      find.ancestor(of: find.text(label), matching: find.byType(ListTile)),
    );
    expect(choice('Buy').enabled, isTrue);
    expect(choice('Sell').enabled, isTrue);
    expect(choice('Expense').enabled, isTrue);
  });
}
