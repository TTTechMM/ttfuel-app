import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/transaction_type.dart';

import 'support/harness.dart';
import 'support/home.dart';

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

  testWidgets('each total wears the colour of its transaction type', (
    tester,
  ) async {
    await pumpHome(tester, homeApi());

    for (final (label, type) in [
      ('Buy amount', TransactionType.buy),
      ('Liters bought', TransactionType.buy),
      ('Sell amount', TransactionType.sell),
      ('Liters sold', TransactionType.sell),
      ('Expense amount', TransactionType.expense),
    ]) {
      expectRowWearsType(tester, label, type);
    }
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

  testWidgets('an owner sees each fuel tank\'s Current Cost', (tester) async {
    await pumpHome(tester, homeApi());

    expect(find.text('Current Cost: 4,376,750 Ks'), findsOneWidget);
    expect(find.text('Current Cost: 0 Ks'), findsNWidgets(2));
  });

  testWidgets('a manager sees no Current Cost even when the API sends it', (
    tester,
  ) async {
    final api = homeApi()..on('GET', '/auth/me', 200, meJson(role: 'manager'));
    await pumpHome(tester, api);

    expect(find.text('1,250.5 L / 5,000 L'), findsOneWidget);
    expect(find.textContaining('Current Cost'), findsNothing);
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

  testWidgets('returning to the app reloads Home, stations included', (
    tester,
  ) async {
    final api = homeApi();
    await pumpHome(tester, api);

    api
      ..on('GET', '/transactions/summary', 200, summaryJson(buyAmount: '1.00'))
      ..on(
        'GET',
        '/options/stations',
        200,
        envelope([
          {'id': 1, 'name': 'Hlaing Station'},
          {'id': 3, 'name': 'Thingangyun Station'},
        ]),
      );
    await leaveAndReturn(tester);

    expect(find.text('1 Ks'), findsOneWidget);
    expect(api.sent('GET', '/stations'), hasLength(2));
    await tester.tap(find.text('All stations'));
    await tester.pumpAndSettle();
    expect(find.text('Thingangyun Station').last, findsOneWidget);
  });
}
