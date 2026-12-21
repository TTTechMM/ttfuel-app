import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/transactions.dart';

/// [transactionsApi] plus Hlaing Station's fuel pumps and the active
/// employees.
FakeApi sellApi() => transactionsApi()
  ..on(
    'GET',
    '/options/fuel-pumps',
    200,
    envelope([
      {'id': 31, 'name': 'Pump 1 (Tank A)'},
      {'id': 32, 'name': 'Pump 2 (Tank B)'},
    ]),
  )
  ..on(
    'GET',
    '/options/employees',
    200,
    envelope([
      {'id': 41, 'name': 'Ko Ko'},
      {'id': 42, 'name': 'Ma Hla'},
    ]),
  )
  ..on('POST', '/transactions', 201, envelope(sellJson(9)));

Future<void> openSellForm(WidgetTester tester, FakeApi api) async {
  await openTransactions(tester, api);
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sell'));
  await tester.pumpAndSettle();
}

/// Fills in a complete sell at Hlaing Station.
Future<void> fillSell(WidgetTester tester) async {
  await choose(tester, 'Station', 'Hlaing Station');
  await choose(tester, 'Fuel pump', 'Pump 1 (Tank A)');
  await choose(tester, 'Employee (optional)', 'Ko Ko');
  await tester.enterText(fieldLabelled('Liter price'), '3600');
  await tester.enterText(fieldLabelled('Total liters'), '40');
  await tester.pump();
}

/// Sets the time labelled [label] to [hour]:[minute] today, through the
/// pickers' keyboard input.
Future<void> pickTime(
  WidgetTester tester,
  String label,
  String hour,
  String minute,
) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.keyboard_outlined));
  await tester.pumpAndSettle();
  final inPicker = find.descendant(
    of: find.byType(Dialog),
    matching: find.byType(TextField),
  );
  await tester.enterText(inPicker.at(0), hour);
  await tester.enterText(inPicker.at(1), minute);
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a long fuel pump name fits in its picker', (tester) async {
    const long = 'Forecourt pump number 12 (Octane 92 underground tank B)';
    final api = sellApi()
      ..on(
        'GET',
        '/options/fuel-pumps',
        200,
        envelope([
          {'id': 31, 'name': long},
        ]),
      );
    await openSellForm(tester, api);

    await choose(tester, 'Station', 'Hlaing Station');
    await choose(tester, 'Fuel pump', long);

    expect(tester.takeException(), isNull);
  });

  testWidgets('a long employee name fits in its picker', (tester) async {
    usePhoneScreen(tester);
    const long = 'Daw Khin Thandar Aung Myint Myat Moe Hnin Wai Phyu';
    final api = sellApi()
      ..on(
        'GET',
        '/options/employees',
        200,
        envelope([
          {'id': 41, 'name': long},
        ]),
      );
    await openSellForm(tester, api);

    await choose(tester, 'Station', 'Hlaing Station');
    await choose(tester, 'Employee (optional)', long);

    expect(tester.takeException(), isNull);
  });

  testWidgets('records a sell, then the list and Home reload', (tester) async {
    final api = sellApi();
    await openSellForm(tester, api);

    expect(find.text('New Sell'), findsOneWidget);
    // Only a buy has a transport charge.
    expect(find.text('Transport charge per liter'), findsNothing);
    // Started now, ended when it started.
    expect(find.text('22 Nov 2026, 10:00 AM'), findsNWidgets(2));
    expect(find.text('Choose a station first'), findsNWidgets(2));
    expect(api.sent('GET', '/options/fuel-pumps'), isEmpty);
    expect(api.sent('GET', '/options/employees'), isEmpty);

    await fillSell(tester);
    expect(api.sent('GET', '/options/fuel-pumps').single.uri.queryParameters, {
      'stationId': '1',
      'pagination': 'false',
    });
    expect(api.sent('GET', '/options/employees').single.uri.queryParameters, {
      'stationId': '1',
      'pagination': 'false',
    });
    expect(
      tester.widget<TextField>(fieldLabelled('Total amount')).controller!.text,
      '144000',
    );

    final summaryLoads = api.sent('GET', '/transactions/summary').length;
    final stockLoads = api.sent('GET', '/stations').length;
    api.on(
      'GET',
      '/transactions',
      200,
      pageJson([sellJson(9, station: 'New Sell Station')]),
    );
    await save(tester);

    expect(api.sent('POST', '/transactions').single.data, {
      'transactionType': 'sell',
      'stationId': 1,
      'fuelPumpId': 31,
      'userId': 41,
      'startedAt': '2026-11-22T10:00:00+06:30',
      'endedAt': '2026-11-22T10:00:00+06:30',
      'literPrice': '3600',
      'totalLiter': '40',
      'totalAmount': '144000',
      'note': null,
    });
    expect(find.text('Transaction recorded.'), findsOneWidget);
    expect(find.text('Sell · New Sell Station'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(
      api.sent('GET', '/transactions/summary').length,
      greaterThan(summaryLoads),
    );
    expect(api.sent('GET', '/stations').length, greaterThan(stockLoads));
  });

  testWidgets('records a sell with the employee cleared, credited to no one', (
    tester,
  ) async {
    final api = sellApi();
    await openSellForm(tester, api);
    expect(find.byTooltip('Clear'), findsNothing);

    await fillSell(tester);
    await tester.ensureVisible(find.byTooltip('Clear'));
    await tester.tap(find.byTooltip('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Ko Ko'), findsNothing);
    expect(find.byTooltip('Clear'), findsNothing);

    await save(tester);
    expect(
      api.sent('POST', '/transactions').single.data,
      containsPair('userId', null),
    );
    expect(find.text('Transaction recorded.'), findsOneWidget);
  });

  testWidgets('the no-buy-yet error shows under total liters', (tester) async {
    const noBuy = 'Record a buy into this fuel tank before selling from it.';
    final api = sellApi()
      ..on('POST', '/transactions', 400, {
        'message': 'Validation failed',
        'errors': {
          'totalLiter': [noBuy],
        },
      });
    await openSellForm(tester, api);
    await fillSell(tester);
    await save(tester);

    final liters = tester.widget<InputDecorator>(
      find.descendant(
        of: fieldLabelled('Total liters'),
        matching: find.byType(InputDecorator),
      ),
    );
    expect(liters.decoration.errorText, noBuy);
    expect(find.text('New Sell'), findsOneWidget);
    expect(find.text('Pump 1 (Tank A)'), findsOneWidget);
    expect(find.text('Ko Ko'), findsOneWidget);
  });

  testWidgets('missing fields are flagged without sending anything', (
    tester,
  ) async {
    final api = sellApi();
    await openSellForm(tester, api);
    await save(tester);

    expect(api.sent('POST', '/transactions'), isEmpty);
    // Station, fuel pump, liter price, total liters, total amount; the
    // employee is optional.
    expect(find.text('Required'), findsNWidgets(5));
  });

  testWidgets('an end before the start is refused before sending', (
    tester,
  ) async {
    final api = sellApi();
    await openSellForm(tester, api);
    await fillSell(tester);

    await pickTime(tester, 'Ended', '9', '30');
    expect(find.text('22 Nov 2026, 10:00 AM'), findsOneWidget);
    expect(find.text('22 Nov 2026, 9:30 AM'), findsOneWidget);

    await save(tester);
    expect(api.sent('POST', '/transactions'), isEmpty);
    expect(find.text("Can't be before the start"), findsOneWidget);
  });

  testWidgets('a start later today is refused before sending', (tester) async {
    final api = sellApi();
    await openSellForm(tester, api);
    await fillSell(tester);

    // The end follows the start until it is set on its own.
    await pickTime(tester, 'Started', '11', '30');
    expect(find.text('22 Nov 2026, 11:30 AM'), findsNWidgets(2));

    await save(tester);
    expect(api.sent('POST', '/transactions'), isEmpty);
    expect(find.text("Can't be in the future"), findsNWidgets(2));
  });

  testWidgets('the employee picker waits for a station', (tester) async {
    final api = sellApi();
    await openSellForm(tester, api);

    await tester.ensureVisible(find.text('Employee (optional)'));
    await tester.tap(find.text('Employee (optional)'));
    await tester.pumpAndSettle();

    expect(find.text('Ko Ko'), findsNothing);
    expect(api.sent('GET', '/options/employees'), isEmpty);
  });

  testWidgets('the fuel pump and the employee follow the station', (
    tester,
  ) async {
    final api = sellApi();
    await openSellForm(tester, api);
    await fillSell(tester);

    api.on(
      'GET',
      '/options/employees',
      200,
      envelope([
        {'id': 43, 'name': 'Aung Aung'},
      ]),
    );
    await tester.ensureVisible(find.text('Hlaing Station'));
    await tester.pumpAndSettle();
    await choose(tester, 'Hlaing Station', 'Mayangone Station');
    expect(find.text('Pump 1 (Tank A)'), findsNothing);
    expect(find.text('Ko Ko'), findsNothing);
    expect(api.sent('GET', '/options/fuel-pumps').last.uri.queryParameters, {
      'stationId': '2',
      'pagination': 'false',
    });
    expect(api.sent('GET', '/options/employees').last.uri.queryParameters, {
      'stationId': '2',
      'pagination': 'false',
    });

    await choose(tester, 'Employee (optional)', 'Aung Aung');
    await choose(tester, 'Fuel pump', 'Pump 2 (Tank B)');
    await tester.enterText(fieldLabelled('Liter price'), '3600');
    await tester.enterText(fieldLabelled('Total liters'), '40');
    await save(tester);
    expect(
      api.sent('POST', '/transactions').single.data,
      containsPair('userId', 43),
    );
  });

  testWidgets('a station with no active employees says so', (tester) async {
    final api = sellApi()..on('GET', '/options/employees', 200, envelope([]));
    await openSellForm(tester, api);

    await choose(tester, 'Station', 'Hlaing Station');

    expect(find.text('No active employees at this station'), findsOneWidget);
  });

  testWidgets("the API's employee error shows under the picker", (
    tester,
  ) async {
    const notHere = 'The employee does not belong to this station.';
    final api = sellApi()
      ..on('POST', '/transactions', 400, {
        'message': 'Validation failed',
        'errors': {
          'userId': [notHere],
        },
      });
    await openSellForm(tester, api);
    await fillSell(tester);
    await save(tester);

    expect(find.text(notHere), findsOneWidget);
    expect(find.text('Ko Ko'), findsOneWidget);
  });
}
