import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/stations.dart';

/// A manager who reaches an owner-only screen by its address, not through
/// the app's own buttons, lands on the screen above it instead.
void main() {
  FakeApi managerApi() => stationsApi()
    ..on('GET', '/auth/me', 200, meJson(role: 'manager'))
    ..on('GET', '/stations/1', 200, stationDetailJson());

  Future<void> signIn(WidgetTester tester, FakeApi api) =>
      pumpApp(tester, api: api, tokens: InMemoryTokenStore(signedInTokens));

  testWidgets('a manager sent to Company lands on More', (tester) async {
    final api = managerApi();
    await signIn(tester, api);

    await openLink(tester, '/more/company');

    expect(find.widgetWithText(AppBar, 'More'), findsOneWidget);
    expect(api.sent('GET', '/company'), isEmpty);
  });

  testWidgets('a manager sent to add a fuel tank lands on the station', (
    tester,
  ) async {
    await signIn(tester, managerApi());

    await openLink(tester, '/stations/1/tanks/new');

    expect(find.text('Add fuel tank'), findsNothing);
    expect(find.widgetWithText(AppBar, 'Hlaing Station'), findsOneWidget);
  });

  testWidgets('a manager sent to edit a fuel tank lands on the station', (
    tester,
  ) async {
    await signIn(tester, managerApi());

    await openLink(tester, '/stations/1/tanks/11/edit');

    expect(find.text('Edit fuel tank'), findsNothing);
    expect(find.widgetWithText(AppBar, 'Hlaing Station'), findsOneWidget);
  });

  testWidgets('an owner sent to add a fuel tank gets the form', (tester) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson());
    await signIn(tester, api);

    await openLink(tester, '/stations/1/tanks/new');

    expect(find.widgetWithText(AppBar, 'Add fuel tank'), findsOneWidget);
  });

  testWidgets('a manager sent to add a station lands on Stations', (
    tester,
  ) async {
    await signIn(tester, managerApi());

    await openLink(tester, '/stations/new');

    expect(find.text('Add station'), findsNothing);
    expect(find.widgetWithText(AppBar, 'Stations'), findsOneWidget);
  });

  testWidgets('an owner sent to add a station gets the form', (tester) async {
    await signIn(tester, stationsApi());

    await openLink(tester, '/stations/new');

    expect(find.widgetWithText(AppBar, 'Add station'), findsOneWidget);
  });
}
