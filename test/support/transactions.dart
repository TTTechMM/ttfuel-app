/// A signed-in owner's Transactions tab, and filling in its forms.
library;

import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Map<String, Object?> sellJson(
  int id, {
  String station = 'Hlaing Station',
  String? deletedAt,
}) => {
  'id': id,
  'transactionType': 'sell',
  'companyId': 7,
  'stationId': 1,
  'fuelTankId': 11,
  'fuelPumpId': 31,
  'userId': 41,
  'transactedAt': '2026-11-20T15:00:00+06:30',
  'startedAt': '2026-11-20T08:00:00+06:30',
  'endedAt': '2026-11-20T15:00:00+06:30',
  'literPrice': '3500.00',
  'transportCharge': null,
  'totalLiter': '120.50',
  'totalAmount': '421750.00',
  'note': 'Morning shift',
  'createdAt': '2026-11-20T15:05:00+06:30',
  'updatedAt': '2026-11-20T15:05:00+06:30',
  'deletedAt': deletedAt,
  'station': {'id': 1, 'name': station},
  'fuelTank': {'id': 11, 'name': 'Tank A', 'fuelType': 'octane92'},
  'fuelPump': {'id': 31, 'name': 'Pump 1'},
  'employee': {'id': 41, 'name': 'Ko Ko'},
};

Map<String, Object?> expenseJson(int id) => {
  'id': id,
  'transactionType': 'expense',
  'companyId': 7,
  'stationId': null,
  'fuelTankId': null,
  'fuelPumpId': null,
  'userId': null,
  'transactedAt': '2026-11-18T10:00:00+06:30',
  'startedAt': null,
  'endedAt': null,
  'literPrice': null,
  'totalLiter': null,
  'totalAmount': '50000.00',
  'note': null,
  'createdAt': '2026-11-18T10:01:00+06:30',
  'updatedAt': '2026-11-18T10:01:00+06:30',
  'deletedAt': null,
  'station': null,
  'fuelTank': null,
  'fuelPump': null,
  'employee': null,
};

/// A signed-in owner whose transactions load successfully.
FakeApi transactionsApi() => FakeApi()
  ..on('POST', '/auth/refresh', 200, renewedTokenJson)
  ..on('GET', '/auth/me', 200, meJson())
  ..on('GET', '/transactions/summary', 200, envelope(null))
  ..on('GET', '/stations', 200, pageJson(<Object?>[]))
  ..on('GET', '/options/stations', 200, stationOptionsJson)
  ..on('GET', '/transactions', 200, pageJson([sellJson(1), expenseJson(2)]));

Future<void> openTransactions(WidgetTester tester, FakeApi api) async {
  await pumpApp(tester, api: api, tokens: InMemoryTokenStore(signedInTokens));
  await tester.tap(find.text('Transactions'));
  await tester.pumpAndSettle();
}

Future<void> choose(WidgetTester tester, String from, String to) async {
  await tester.tap(find.text(from));
  await tester.pumpAndSettle();
  await tester.tap(find.text(to).last);
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Save'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
}
