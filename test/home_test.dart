import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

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
  String capacity,
) => {
  'id': id,
  'name': name,
  'fuelType': fuelType,
  'capacity': capacity,
  'currentAmount': currentAmount,
  'currentCost': '0.00',
  'fuelPumps': <Object?>[],
};

final hlaingStock = {
  'id': 1,
  'name': 'Hlaing Station',
  'fuelTanksCount': 2,
  'fuelPumpsCount': 0,
  'fuelTanks': [
    tankJson(11, 'Tank A', 'octane92', '1250.50', '5000.00'),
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

final stationOptionsJson = envelope([
  {'id': 1, 'name': 'Hlaing Station'},
  {'id': 2, 'name': 'Mayangone Station'},
]);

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

/// The query of the last summary request, as sent on the wire.
Map<String, String> lastSummaryQuery(FakeApi api) =>
    api.sent('GET', '/transactions/summary').last.uri.queryParameters;

void main() {
  testWidgets('Home shows this month so far, with the five totals', (
    tester,
  ) async {
    final api = homeApi();
    await pumpHome(tester, api);

    expect(lastSummaryQuery(api), {
      'startDate': '2026-11-01',
      'endDate': '2026-11-22',
    });
    expect(find.text('1 Nov 2026 – 22 Nov 2026'), findsOneWidget);
    expect(find.text('12,500,000 Ks'), findsOneWidget);
    expect(find.text('9,800,000.50 Ks'), findsOneWidget);
    expect(find.text('350,000 Ks'), findsOneWidget);
    expect(find.text('5,000 L'), findsOneWidget);
    expect(find.text('3,920.5 L'), findsOneWidget);
    expect(find.text('Buy amount'), findsOneWidget);
    expect(find.text('Sell amount'), findsOneWidget);
    expect(find.text('Expense amount'), findsOneWidget);
    expect(find.text('Liters bought'), findsOneWidget);
    expect(find.text('Liters sold'), findsOneWidget);
  });

  testWidgets('"this month" follows the Yangon clock, not the phone', (
    tester,
  ) async {
    final api = homeApi();
    // 31 Oct 2026, 18:00 UTC is already 1 Nov, 00:30 in Yangon.
    await pumpApp(
      tester,
      api: api,
      tokens: InMemoryTokenStore(signedInTokens),
      now: DateTime.utc(2026, 10, 31, 18),
    );

    expect(lastSummaryQuery(api), {
      'startDate': '2026-11-01',
      'endDate': '2026-11-01',
    });
  });

  testWidgets('choosing a station reloads the totals for that station', (
    tester,
  ) async {
    final api = homeApi();
    await pumpHome(tester, api);

    await tester.tap(find.text('All stations'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mayangone Station').last);
    await tester.pumpAndSettle();

    expect(lastSummaryQuery(api), {
      'startDate': '2026-11-01',
      'endDate': '2026-11-22',
      'stationId': '2',
    });
    expect(api.sent('GET', '/options/stations').single.uri.queryParameters, {
      'pagination': 'false',
    });
  });

  testWidgets('picking a period reloads the totals for those days', (
    tester,
  ) async {
    final api = homeApi();
    await pumpHome(tester, api);

    await tester.tap(find.text('1 Nov 2026 – 22 Nov 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '10/05/2026');
    await tester.enterText(find.byType(TextField).last, '10/20/2026');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(lastSummaryQuery(api), {
      'startDate': '2026-10-05',
      'endDate': '2026-10-20',
    });
    expect(find.text('5 Oct 2026 – 20 Oct 2026'), findsOneWidget);
  });

  testWidgets('each fuel tank shows its stock against capacity by station', (
    tester,
  ) async {
    final api = homeApi();
    await pumpHome(tester, api);
    await tester.scrollUntilVisible(find.text('Tank C'), 200);

    expect(api.sent('GET', '/stations').single.uri.queryParameters, {
      'include': 'fuelTanks',
      'page': '1',
      'size': '100',
    });
    expect(find.text('Hlaing Station'), findsOneWidget);
    expect(find.text('Mayangone Station'), findsOneWidget);
    expect(find.text('Octane 92'), findsOneWidget);
    expect(find.text('Diesel'), findsOneWidget);
    expect(find.text('Premium'), findsOneWidget);
    expect(find.text('1,250.5 L / 5,000 L'), findsOneWidget);
    expect(find.text('0 L / 8,000 L'), findsOneWidget);
    expect(find.text('3,000 L / 3,000 L'), findsOneWidget);
    final bars = tester
        .widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )
        .map((bar) => bar.value);
    expect(bars, [closeTo(0.2501, 0.0001), 0, 1]);
  });

  testWidgets('stock covers every station, however many pages they take', (
    tester,
  ) async {
    final api = homeApi()
      ..once('GET', '/stations', 200, pageJson([hlaingStock], nextPage: 2))
      ..on('GET', '/stations', 200, pageJson([mayangoneStock], page: 2));
    await pumpHome(tester, api);
    await tester.scrollUntilVisible(find.text('Tank C'), 200);

    expect(
      api.sent('GET', '/stations').map((r) => r.uri.queryParameters['page']),
      ['1', '2'],
    );
    expect(find.text('Tank A'), findsOneWidget);
    expect(find.text('3,000 L / 3,000 L'), findsOneWidget);
  });

  testWidgets('offline Home says so, and Retry loads it', (tester) async {
    final api = homeApi()
      ..offline('GET', '/transactions/summary')
      ..offline('GET', '/profit/summary')
      ..offline('GET', '/stations');
    await pumpHome(tester, api);

    const noConnection = 'No connection. Check your internet and try again.';
    expect(find.text(noConnection), findsNWidgets(3));

    api
      ..on('GET', '/transactions/summary', 200, summaryJson())
      ..on('GET', '/profit/summary', 200, zeroProfitJson)
      ..on('GET', '/stations', 200, stationsJson);
    for (var i = 0; i < 3; i++) {
      await tester.scrollUntilVisible(find.text('Retry').first, 200);
      await tester.tap(find.text('Retry').first);
      await tester.pumpAndSettle();
    }

    expect(find.text(noConnection), findsNothing);
    expect(find.text('12,500,000 Ks'), findsOneWidget);
    expect(find.text('1,250.5 L / 5,000 L'), findsOneWidget);
  });

  testWidgets('pulling down reloads the totals and the stock', (tester) async {
    final api = homeApi();
    await pumpHome(tester, api);

    api.on('GET', '/transactions/summary', 200, summaryJson(buyAmount: '1.00'));
    await tester.fling(find.text('Buy amount'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(api.sent('GET', '/transactions/summary'), hasLength(2));
    expect(api.sent('GET', '/stations'), hasLength(2));
    expect(find.text('1 Ks'), findsOneWidget);
  });
}
