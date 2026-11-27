import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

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

Map<String, Object?> page(List<Object?> rows, {int? nextPage, int page = 1}) =>
    {
      ...envelope(rows),
      'meta': {
        'totalItems': rows.length,
        'totalPages': nextPage ?? page,
        'page': page,
        'size': 20,
        'nextPage': nextPage,
        'previousPage': page > 1 ? page - 1 : null,
      },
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
    page([
      stationRow(1, 'Hlaing Station', tanks: 2, pumps: 3),
      stationRow(2, 'Mayangone Station', tanks: 1, pumps: 1),
    ]),
  );

Future<void> openStations(WidgetTester tester, FakeApi api) async {
  await pumpApp(tester, api: api, tokens: InMemoryTokenStore(signedInTokens));
  await tester.tap(find.text('Stations'));
  await tester.pumpAndSettle();
}

/// The query of the last station list request, as sent on the wire.
Map<String, String> lastListQuery(FakeApi api) =>
    api.sent('GET', '/stations').last.uri.queryParameters;

Map<String, Object?> stationDetailJson({
  String name = 'Hlaing Station',
  String? phone = '09111222333',
  String? address = 'Hlaing, Yangon',
}) => envelope({
  'id': 1,
  'companyId': 7,
  'name': name,
  'phone': phone,
  'address': address,
  'fuelTanks': [
    {
      'id': 11,
      'name': 'Tank A',
      'fuelType': 'octane92',
      'capacity': '5000.00',
      'currentAmount': '1250.50',
      'currentCost': '4376750.00',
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
      'currentCost': '0.00',
      'fuelPumps': [
        {'id': 103, 'name': 'Pump 3'},
      ],
    },
  ],
});

Future<void> openHlaing(WidgetTester tester, FakeApi api) async {
  await openStations(tester, api);
  await tester.tap(find.text('Hlaing Station'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('station detail shows its fuel tanks with Current Cost', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson());
    await openHlaing(tester, api);

    expect(find.text('09111222333'), findsOneWidget);
    expect(find.text('Hlaing, Yangon'), findsOneWidget);

    expect(find.text('Octane 92'), findsOneWidget);
    expect(find.text('1,250.5 L / 5,000 L'), findsOneWidget);
    expect(find.text('Current Cost: 4,376,750 Ks'), findsOneWidget);

    expect(find.text('Diesel'), findsOneWidget);
    expect(find.text('0 L / 8,000 L'), findsOneWidget);
    expect(find.text('Current Cost: 0 Ks'), findsOneWidget);
  });

  testWidgets(
    'station detail shows each fuel pump and the tank it draws from',
    (tester) async {
      final api = stationsApi()
        ..on('GET', '/stations/1', 200, stationDetailJson());
      await openHlaing(tester, api);
      await tester.scrollUntilVisible(
        find.text('Pump 3'),
        300,
        scrollable: find.byType(Scrollable).last,
      );

      for (final (pump, tank) in [
        ('Pump 1', 'Tank A'),
        ('Pump 2', 'Tank A'),
        ('Pump 3', 'Tank B'),
      ]) {
        expect(
          find.descendant(
            of: find.widgetWithText(ListTile, pump),
            matching: find.text(tank),
          ),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets('pulling down reloads station detail', (tester) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson());
    await openHlaing(tester, api);

    api.on('GET', '/stations/1', 200, stationDetailJson(address: 'Insein Rd'));
    await tester.fling(find.text('Hlaing, Yangon'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(api.sent('GET', '/stations/1'), hasLength(2));
    expect(find.text('Insein Rd'), findsOneWidget);
  });

  Future<void> openEdit(WidgetTester tester, FakeApi api) async {
    await openHlaing(tester, api);
    await tester.tap(find.byTooltip('Edit station'));
    await tester.pumpAndSettle();
  }

  testWidgets('editing a station sends its name, phone and address', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson())
      ..on(
        'PATCH',
        '/stations/1',
        200,
        stationDetailJson(
          name: 'Hlaing Main',
          phone: '09444555666',
          address: 'Insein Rd',
        ),
      );
    await openEdit(tester, api);

    expect(find.text('Hlaing Station'), findsWidgets);
    await tester.enterText(fieldLabelled('Name'), 'Hlaing Main');
    await tester.enterText(fieldLabelled('Phone'), '09444555666');
    await tester.enterText(fieldLabelled('Address'), 'Insein Rd');
    api.on(
      'GET',
      '/stations/1',
      200,
      stationDetailJson(
        name: 'Hlaing Main',
        phone: '09444555666',
        address: 'Insein Rd',
      ),
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('PATCH', '/stations/1').single.data, {
      'name': 'Hlaing Main',
      'phone': '09444555666',
      'address': 'Insein Rd',
    });
    expect(find.text('Saved.'), findsOneWidget);
    // Back on station detail, which shows the saved details.
    expect(find.byTooltip('Edit station'), findsOneWidget);
    expect(find.text('Insein Rd'), findsOneWidget);
  });

  testWidgets('a rejected station field shows under that field', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson())
      ..on('PATCH', '/stations/1', 400, {
        'message': 'Validation failed.',
        'errors': {
          'name': ['The name field is required.'],
          'phone': ['The phone must not contain emoji.'],
        },
      });
    await openEdit(tester, api);

    await tester.enterText(fieldLabelled('Name'), '');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    TextField field(String label) => tester.widget(fieldLabelled(label));
    expect(field('Name').decoration?.errorText, 'The name field is required.');
    expect(
      field('Phone').decoration?.errorText,
      'The phone must not contain emoji.',
    );
    expect(field('Address').decoration?.errorText, isNull);
    expect(find.text('Saved.'), findsNothing);
  });

  testWidgets('the Stations tab lists the company\'s stations', (tester) async {
    final api = stationsApi();
    await openStations(tester, api);

    expect(find.text('Hlaing Station'), findsOneWidget);
    expect(find.text('Mayangone Station'), findsOneWidget);
    expect(find.text('2 fuel tanks · 3 fuel pumps'), findsOneWidget);
    expect(lastListQuery(api), containsPair('page', '1'));
  });

  testWidgets('searching sends the search to the API and shows its answer', (
    tester,
  ) async {
    final api = stationsApi();
    await openStations(tester, api);

    api.on(
      'GET',
      '/stations',
      200,
      page([stationRow(2, 'Mayangone Station', tanks: 1, pumps: 1)]),
    );
    await tester.enterText(find.byType(SearchBar), 'mayan');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(lastListQuery(api), containsPair('search', 'mayan'));
    expect(lastListQuery(api), containsPair('page', '1'));
    expect(find.text('Hlaing Station'), findsNothing);
    expect(find.text('Mayangone Station'), findsOneWidget);
  });

  testWidgets('scrolling to the end loads the next page', (tester) async {
    final api = stationsApi()
      ..once(
        'GET',
        '/stations',
        200,
        envelope(<Object?>[]), // Home's stock request comes first.
      )
      ..once(
        'GET',
        '/stations',
        200,
        page([
          for (var i = 1; i <= 20; i++)
            stationRow(i, 'Station ${'$i'.padLeft(2, '0')}'),
        ], nextPage: 2),
      )
      ..on(
        'GET',
        '/stations',
        200,
        page([stationRow(21, 'Station 21')], page: 2),
      );
    await openStations(tester, api);

    expect(find.text('Station 21'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Station 21'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Station 21'), findsOneWidget);
    expect(lastListQuery(api), containsPair('page', '2'));
  });

  testWidgets('the station list offers Retry when offline', (tester) async {
    final api = stationsApi()..offline('GET', '/stations');
    await openStations(tester, api);

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
    api.on('GET', '/stations', 200, page([stationRow(1, 'Hlaing Station')]));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Hlaing Station'), findsOneWidget);
  });
}
