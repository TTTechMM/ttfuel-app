/// A signed-in owner's Home that loads successfully.
library;

import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Map<String, Object?> summaryJson({
  String buyAmount = '12500000.00',
  String sellAmount = '9800000.50',
  String expenseAmount = '350000.00',
  String buyLiter = '5000.00',
  String sellLiter = '3920.50',
}) => envelope({
  'buyAmount': buyAmount,
  'sellAmount': sellAmount,
  'expenseAmount': expenseAmount,
  'buyLiter': buyLiter,
  'sellLiter': sellLiter,
});

Map<String, Object?> tankJson(
  int id,
  String name,
  String fuelType,
  String currentAmount,
  String capacity, {
  String currentCost = '0.00',
}) => {
  'id': id,
  'name': name,
  'fuelType': fuelType,
  'capacity': capacity,
  'currentAmount': currentAmount,
  'currentCost': currentCost,
  'fuelPumps': <Object?>[],
};

final hlaingStock = {
  'id': 1,
  'name': 'Hlaing Station',
  'fuelTanksCount': 2,
  'fuelPumpsCount': 0,
  'fuelTanks': [
    tankJson(
      11,
      'Tank A',
      'octane92',
      '1250.50',
      '5000.00',
      currentCost: '4376750.00',
    ),
    tankJson(12, 'Tank B', 'diesel', '0.00', '8000.00'),
  ],
};

final mayangoneStock = {
  'id': 2,
  'name': 'Mayangone Station',
  'fuelTanksCount': 1,
  'fuelPumpsCount': 0,
  'fuelTanks': [tankJson(21, 'Tank C', 'premium', '3000.00', '3000.00')],
};

final stationsJson = pageJson([hlaingStock, mayangoneStock]);

/// `GET /profit/summary` for an owner's empty period.
final zeroProfitJson = envelope({
  'revenue': '0.00',
  'costOfFuelSold': '0.00',
  'grossProfit': '0.00',
  'expenses': '0.00',
  'netProfit': '0.00',
  'uncostedSellCount': 0,
});

/// A signed-in owner whose Home loads successfully.
FakeApi homeApi() => FakeApi()
  ..on('POST', '/auth/refresh', 200, renewedTokenJson)
  ..on('GET', '/auth/me', 200, meJson())
  ..on('GET', '/transactions/summary', 200, summaryJson())
  ..on('GET', '/profit/summary', 200, zeroProfitJson)
  ..on('GET', '/stations', 200, stationsJson)
  ..on('GET', '/options/stations', 200, stationOptionsJson);

Future<void> pumpHome(WidgetTester tester, FakeApi api) =>
    pumpApp(tester, api: api, tokens: InMemoryTokenStore(signedInTokens));
