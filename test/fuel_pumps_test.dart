import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'stations_test.dart' show openHlaing, stationDetailJson, stationsApi;
import 'support/harness.dart';

Map<String, Object?> pumpJson(int id, String name, int tankId) =>
    envelope({'id': id, 'fuelTankId': tankId, 'name': name});

Future<void> scrollTo(WidgetTester tester, Finder finder) =>
    tester.scrollUntilVisible(
      finder.hitTestable(),
      300,
      scrollable: find.byType(Scrollable).last,
    );

void main() {
  testWidgets('adding a fuel pump sends its name and a tank of the station', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson())
      ..on('POST', '/fuel-pumps', 201, pumpJson(104, 'Pump 4', 12));
    await openHlaing(tester, api);

    await scrollTo(tester, find.text('Pump 3'));
    await tester.tap(find.byTooltip('Add fuel pump'));
    await tester.pumpAndSettle();

    await tester.enterText(fieldLabelled('Name'), 'Pump 4');
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tank B · Diesel').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('POST', '/fuel-pumps').single.data, {
      'fuelTankId': 12,
      'name': 'Pump 4',
    });
    expect(find.text('Saved.'), findsOneWidget);
    // Back on station detail, loaded again.
    expect(find.byTooltip('Edit station'), findsOneWidget);
    expect(api.sent('GET', '/stations/1'), hasLength(2));
  });

  Future<void> openAdd(WidgetTester tester, FakeApi api) async {
    await openHlaing(tester, api);
    await scrollTo(tester, find.text('Pump 3'));
    await tester.tap(find.byTooltip('Add fuel pump'));
    await tester.pumpAndSettle();
  }

  testWidgets('the tank picker offers only the station\'s fuel tanks', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson());
    await openAdd(tester, api);

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();

    expect(find.text('Tank A · Octane 92'), findsWidgets);
    expect(find.text('Tank B · Diesel'), findsWidgets);
    expect(find.byType(DropdownMenuItem<int>), findsNWidgets(2));
  });

  testWidgets('rejected fuel pump fields show under those fields', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson())
      ..on('POST', '/fuel-pumps', 400, {
        'message': 'Validation failed.',
        'errors': {
          'name': ['The name field is required.'],
          'fuelTankId': ['The fuel tank field is required.'],
        },
      });
    await openAdd(tester, api);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('POST', '/fuel-pumps').single.data, {
      'fuelTankId': null,
      'name': '',
    });
    final TextField name = tester.widget(fieldLabelled('Name'));
    expect(name.decoration?.errorText, 'The name field is required.');
    expect(find.text('The fuel tank field is required.'), findsOneWidget);
    expect(find.text('Saved.'), findsNothing);
    expect(api.sent('GET', '/stations/1'), hasLength(1));
  });

  Future<void> openPump2(WidgetTester tester, FakeApi api) async {
    await openHlaing(tester, api);
    await scrollTo(tester, find.text('Pump 2'));
    await tester.tap(find.text('Pump 2'));
    await tester.pumpAndSettle();
  }

  testWidgets('editing a fuel pump sends its new name and tank', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson())
      ..on('PATCH', '/fuel-pumps/102', 200, pumpJson(102, 'Pump 2B', 12));
    await openPump2(tester, api);

    expect(find.text('Edit fuel pump'), findsOneWidget);
    expect(find.text('Pump 2'), findsOneWidget);
    expect(find.text('Tank A · Octane 92'), findsOneWidget);

    await tester.enterText(fieldLabelled('Name'), 'Pump 2B');
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tank B · Diesel').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('PATCH', '/fuel-pumps/102').single.data, {
      'fuelTankId': 12,
      'name': 'Pump 2B',
    });
    expect(find.text('Saved.'), findsOneWidget);
    expect(find.byTooltip('Edit station'), findsOneWidget);
    expect(api.sent('GET', '/stations/1'), hasLength(2));
  });

  testWidgets('a fuel pump is deleted only after confirming', (tester) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson())
      ..on('DELETE', '/fuel-pumps/102', 200, envelope(null));
    await openPump2(tester, api);

    await tester.tap(find.byTooltip('Delete fuel pump'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Pump 2?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.sent('DELETE', '/fuel-pumps/102'), isEmpty);

    await tester.tap(find.byTooltip('Delete fuel pump'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(api.sent('DELETE', '/fuel-pumps/102'), hasLength(1));
    expect(find.text('Fuel pump deleted.'), findsOneWidget);
    expect(find.byTooltip('Edit station'), findsOneWidget);
    expect(api.sent('GET', '/stations/1'), hasLength(2));
  });

  testWidgets('a refused delete shows why and stays on the pump', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson())
      ..on('DELETE', '/fuel-pumps/102', 404, {
        'message': 'Fuel pump not found.',
      });
    await openPump2(tester, api);

    await tester.tap(find.byTooltip('Delete fuel pump'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Fuel pump not found.'), findsOneWidget);
    expect(find.text('Edit fuel pump'), findsOneWidget);
  });
}
