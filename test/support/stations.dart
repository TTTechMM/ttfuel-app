/// A signed-in owner's Stations tab and Hlaing Station's detail.
///
/// `withCurrentCost: false` shapes the detail as the API sends it to a
/// manager, with no `currentCost` on its fuel tanks.
library;

import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Map<String, Object?> stationRow(
  int id,
  String name, {
  int tanks = 0,
  int pumps = 0,
}) => {
  'id': id,
  'companyId': 7,
  'name': name,
  'phone': null,
  'address': null,
  'fuelTanksCount': tanks,
  'fuelPumpsCount': pumps,
};

FakeApi stationsApi() => FakeApi()
  ..on('POST', '/auth/refresh', 200, renewedTokenJson)
  ..on('GET', '/auth/me', 200, meJson())
  // Home loads first; it isn't under test here.
  ..on('GET', '/transactions/summary', 200, envelope(null))
  ..on('GET', '/options/stations', 200, envelope(<Object?>[]))
  ..on(
    'GET',
    '/stations',
    200,
    pageJson([
      stationRow(1, 'Hlaing Station', tanks: 2, pumps: 3),
      stationRow(2, 'Mayangone Station', tanks: 1, pumps: 1),
    ]),
  );

Future<void> openStations(WidgetTester tester, FakeApi api) async {
  await pumpApp(tester, api: api, tokens: InMemoryTokenStore(signedInTokens));
  await tester.tap(find.text('Stations'));
  await tester.pumpAndSettle();
}

Map<String, Object?> stationDetailJson({
  String name = 'Hlaing Station',
  String? phone = '09111222333',
  String? address = 'Hlaing, Yangon',
  bool withTanks = true,
  List<String> managers = const [],
  bool withCurrentCost = true,
}) => envelope({
  'id': 1,
  'companyId': 7,
  'name': name,
  'phone': phone,
  'address': address,
  'managers': [
    for (final (i, name) in managers.indexed) {'id': 50 + i, 'name': name},
  ],
  'fuelTanks': [
    if (withTanks) ...[
      {
        'id': 11,
        'name': 'Tank A',
        'fuelType': 'octane92',
        'capacity': '5000.00',
        'currentAmount': '1250.50',
        if (withCurrentCost) 'currentCost': '4376750.00',
        'fuelPumps': [
          {'id': 101, 'name': 'Pump 1'},
          {'id': 102, 'name': 'Pump 2'},
        ],
      },
      {
        'id': 12,
        'name': 'Tank B',
        'fuelType': 'diesel',
        'capacity': '8000.00',
        'currentAmount': '0.00',
        if (withCurrentCost) 'currentCost': '0.00',
        'fuelPumps': [
          {'id': 103, 'name': 'Pump 3'},
        ],
      },
    ],
  ],
});

Future<void> openHlaing(WidgetTester tester, FakeApi api) async {
  await openStations(tester, api);
  await tester.tap(find.text('Hlaing Station'));
  await tester.pumpAndSettle();
}
