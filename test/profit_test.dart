import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/features/profit/profit_screen.dart';

import 'support/harness.dart';
import 'support/home.dart';

/// `GET /profit/summary` as the API sends it to an owner.
Map<String, Object?> profitSummaryJson({
  String revenue = '9800000.50',
  String costOfFuelSold = '7000000.00',
  String grossProfit = '2800000.50',
  String expenses = '350000.00',
  String? netProfit = '2450000.50',
}) => envelope({
  'revenue': revenue,
  'costOfFuelSold': costOfFuelSold,
  'grossProfit': grossProfit,
  'expenses': expenses,
  'netProfit': ?netProfit,
  'uncostedSellCount': 3,
});

/// A Home whose Profit card loads for [role].
FakeApi profitApi({String role = 'owner'}) => homeApi()
  ..on('GET', '/auth/me', 200, meJson(role: role))
  ..on('GET', '/profit/summary', 200, profitSummaryJson());

Map<String, String> lastQuery(FakeApi api, String path) =>
    api.sent('GET', path).last.uri.queryParameters;

void main() {
  testWidgets('the Profit card asks for Home\'s period with explicit dates', (
    tester,
  ) async {
    final api = profitApi();
    await pumpHome(tester, api);

    expect(lastQuery(api, '/profit/summary'), {
      'startDate': '2026-11-01',
      'endDate': '2026-11-22',
    });
  });

  testWidgets('an owner\'s Profit card shows the five figures', (tester) async {
    await pumpHome(tester, profitApi());
    await tester.scrollUntilVisible(find.text('Net Profit'), 200);

    expect(find.text('Profit and Loss'), findsOneWidget);
    expect(find.text('Revenue'), findsOneWidget);
    expect(find.text('Cost of Fuel Sold'), findsOneWidget);
    expect(find.text('Gross Profit'), findsOneWidget);
    expect(find.text('Expenses'), findsOneWidget);
    expect(find.text('7,000,000 Ks'), findsOneWidget);
    expect(find.text('2,800,000.50 Ks'), findsOneWidget);
    expect(find.text('2,450,000.50 Ks'), findsOneWidget);
  });

  testWidgets('a manager\'s card has no Net Profit, even when the API sends '
      'one, and labels expenses as station expenses', (tester) async {
    final api = profitApi(role: 'manager');
    await pumpHome(tester, api);
    await tester.scrollUntilVisible(find.text('Station expenses'), 200);

    expect(find.text('Net Profit'), findsNothing);
    expect(find.text('2,450,000.50 Ks'), findsNothing);
    expect(find.text('Expenses'), findsNothing);
    expect(find.text('Gross Profit'), findsOneWidget);
  });

  testWidgets('Net Profit is the API\'s figure, never worked out on the '
      'phone', (tester) async {
    final api = profitApi()
      ..on('GET', '/profit/summary', 200, profitSummaryJson(netProfit: null));
    await pumpHome(tester, api);
    await tester.scrollUntilVisible(find.text('Net Profit'), 200);

    // Gross Profit minus Expenses would be 2,450,000.50 Ks.
    expect(find.text('2,450,000.50 Ks'), findsNothing);
  });

  testWidgets('choosing a station on Home reloads the card for it', (
    tester,
  ) async {
    final api = profitApi();
    await pumpHome(tester, api);

    await chooseStation(tester, 'Mayangone Station');

    expect(lastQuery(api, '/profit/summary'), {
      'startDate': '2026-11-01',
      'endDate': '2026-11-22',
      'stationId': '2',
    });
  });

  testWidgets('pulling Home down reloads the card', (tester) async {
    final api = profitApi();
    await pumpHome(tester, api);

    api.on('GET', '/profit/summary', 200, profitSummaryJson(revenue: '1.00'));
    await tester.fling(find.text('Buy amount'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(api.sent('GET', '/profit/summary'), hasLength(2));
    await tester.scrollUntilVisible(find.text('1 Ks'), 200);
    expect(find.text('1 Ks'), findsOneWidget);
  });

  testWidgets('the Profit screen asks for Home\'s period', (tester) async {
    final api = screenApi();
    await pumpHome(tester, api);
    await openProfit(tester);

    for (final path in ['/profit/by-station', '/profit/by-fuel-type']) {
      expect(lastQuery(api, path), {
        'startDate': '2026-11-01',
        'endDate': '2026-11-22',
      });
    }
  });

  testWidgets('the Profit screen lists stations as the API orders them, '
      'then fuel types with deleted fuel tanks last', (tester) async {
    await pumpHome(tester, screenApi());
    await openProfit(tester);

    // The API's order (by name), a closed station included.
    final rows = [
      'Zaw Station (closed)',
      'Hlaing Station',
      'By fuel type',
      'Octane 92',
      'Diesel',
      'Deleted fuel tank',
    ];
    final shown = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byType(ProfitScreen),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data)
        .where(rows.contains);
    expect(shown, rows);
  });

  testWidgets('an owner\'s station rows carry Expenses and Net Profit; fuel '
      'type rows don\'t', (tester) async {
    await pumpHome(tester, screenApi());
    await openProfit(tester);

    expect(onProfit('Net Profit'), findsNWidgets(2));
    expect(onProfit('-50,000 Ks'), findsOneWidget);
    expect(onProfit('Expenses'), findsNWidgets(2));
    // Fuel-type rows are sells only: three figures each.
    expect(onProfit('Revenue'), findsNWidgets(5));
  });

  testWidgets('a manager\'s Profit screen has no Net Profit anywhere', (
    tester,
  ) async {
    final api = screenApi(role: 'manager');
    await pumpHome(tester, api);
    await openProfit(tester);

    expect(onProfit('Net Profit'), findsNothing);
    expect(onProfit('Expenses'), findsNothing);
    expect(onProfit('Station expenses'), findsNWidgets(2));
  });

  testWidgets('with a station chosen, the screen hides "By station"', (
    tester,
  ) async {
    final api = screenApi();
    await pumpHome(tester, api);
    await chooseStation(tester, 'Hlaing Station');
    await openProfit(tester);

    expect(find.text('By station'), findsNothing);
    expect(find.text('Zaw Station (closed)'), findsNothing);
    expect(api.sent('GET', '/profit/by-station'), isEmpty);
    expect(lastQuery(api, '/profit/by-fuel-type'), {
      'startDate': '2026-11-01',
      'endDate': '2026-11-22',
      'stationId': '1',
    });
    expect(find.text('Octane 92'), findsOneWidget);
  });

  testWidgets('an empty period shows zeros on the card and empty lists', (
    tester,
  ) async {
    final api = profitApi()
      ..on(
        'GET',
        '/profit/summary',
        200,
        profitSummaryJson(
          revenue: '0.00',
          costOfFuelSold: '0.00',
          grossProfit: '0.00',
          expenses: '0.00',
          netProfit: '0.00',
        ),
      )
      ..on('GET', '/profit/by-station', 200, envelope(<Object?>[]))
      ..on('GET', '/profit/by-fuel-type', 200, envelope(<Object?>[]));
    await pumpHome(tester, api);
    await tester.scrollUntilVisible(find.text('Net Profit'), 200);

    expect(find.text('0 Ks'), findsNWidgets(5));

    await openProfit(tester);
    expect(find.text('Nothing in this period'), findsNWidgets(2));
  });

  testWidgets('an offline Profit screen says so, and Retry loads it', (
    tester,
  ) async {
    final api = screenApi()
      ..offline('GET', '/profit/by-station')
      ..offline('GET', '/profit/by-fuel-type');
    await pumpHome(tester, api);
    await openProfit(tester);

    const noConnection = 'No connection. Check your internet and try again.';
    expect(find.text(noConnection), findsNWidgets(2));

    api
      ..on('GET', '/profit/by-station', 200, byStationJson())
      ..on('GET', '/profit/by-fuel-type', 200, byFuelTypeJson);
    await tester.tap(find.text('Retry').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Retry'), 200);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text(noConnection), findsNothing);
    expect(onProfit('Hlaing Station'), findsOneWidget);
    expect(onProfit('Octane 92'), findsOneWidget);
  });
}

Map<String, Object?> stationRow(
  int id,
  String name, {
  required String revenue,
  required String expenses,
  required String netProfit,
}) => {
  'stationId': id,
  'stationName': name,
  'revenue': revenue,
  'costOfFuelSold': '0.00',
  'grossProfit': revenue,
  'expenses': expenses,
  'netProfit': netProfit,
};

/// Rows deliberately not in alphabetical order, to show the API's order is
/// kept. The API sends `netProfit` to an owner only, but the app must not
/// depend on it, so it is sent here for every role.
Map<String, Object?> byStationJson() => envelope([
  stationRow(
    3,
    'Zaw Station (closed)',
    revenue: '0.00',
    expenses: '50000.00',
    netProfit: '-50000.00',
  ),
  stationRow(
    1,
    'Hlaing Station',
    revenue: '400000.00',
    expenses: '100000.00',
    netProfit: '300000.00',
  ),
]);

Map<String, Object?> fuelTypeRow(String? fuelType, String revenue) => {
  'fuelType': fuelType,
  'revenue': revenue,
  'costOfFuelSold': '0.00',
  'grossProfit': revenue,
};

final byFuelTypeJson = envelope([
  fuelTypeRow(null, '1000.00'),
  fuelTypeRow('octane92', '300000.00'),
  fuelTypeRow('diesel', '100000.00'),
]);

FakeApi screenApi({String role = 'owner'}) => profitApi(role: role)
  ..on('GET', '/profit/by-station', 200, byStationJson())
  ..on('GET', '/profit/by-fuel-type', 200, byFuelTypeJson);

/// [text] on the Profit screen, scrolled into view or not, but not on Home
/// beneath it.
Finder onProfit(String text) => find.descendant(
  of: find.byType(ProfitScreen),
  matching: find.text(text, skipOffstage: false),
  skipOffstage: false,
);

Future<void> openProfit(WidgetTester tester) async {
  await tester.scrollUntilVisible(find.text('Profit and Loss'), 200);
  await tester.tap(find.text('Profit and Loss'));
  await tester.pumpAndSettle();
}

Future<void> chooseStation(WidgetTester tester, String name) async {
  await tester.tap(find.text('All stations'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}
