import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/stations.dart';

/// The query of the last station list request, as sent on the wire.
Map<String, String> lastListQuery(FakeApi api) =>
    api.sent('GET', '/stations').last.uri.queryParameters;

void main() {
  testWidgets('an owner sees station detail\'s fuel tanks with Current Cost', (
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

  // The role decides whether the line shows; a value the API didn't send is
  // a dash, as on the profit screen.
  testWidgets('an owner sees a dash for a fuel tank\'s Current Cost the API '
      'left out', (tester) async {
    final api = stationsApi()
      ..on(
        'GET',
        '/stations/1',
        200,
        stationDetailJson(withCurrentCost: false),
      );
    await openHlaing(tester, api);

    expect(find.text('1,250.5 L / 5,000 L'), findsOneWidget);
    expect(find.text('Current Cost: –'), findsNWidgets(2));
  });

  // The API leaves currentCost out for a manager, but one deployed before
  // that change still sends it: the role decides, not the response.
  for (final (shape, withCurrentCost) in [
    ('without currentCost', false),
    ('from an API that still sends currentCost', true),
  ]) {
    testWidgets('a manager sees station detail\'s fuel tanks without Current '
        'Cost, $shape', (tester) async {
      final api = stationsApi()
        ..on('GET', '/auth/me', 200, meJson(role: 'manager'))
        ..on(
          'GET',
          '/stations/1',
          200,
          stationDetailJson(withCurrentCost: withCurrentCost),
        );
      await openHlaing(tester, api);

      expect(find.text('1,250.5 L / 5,000 L'), findsOneWidget);
      expect(find.text('0 L / 8,000 L'), findsOneWidget);
      expect(find.textContaining('Current Cost'), findsNothing);
    });
  }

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

  for (final role in ['owner', 'manager']) {
    testWidgets('station detail lists its managers, seen by the $role', (
      tester,
    ) async {
      final api = stationsApi()
        ..on('GET', '/auth/me', 200, meJson(role: role))
        ..on(
          'GET',
          '/stations/1',
          200,
          stationDetailJson(managers: ['Ma Hla', 'Ko Aung']),
        );
      await openHlaing(tester, api);
      await tester.scrollUntilVisible(
        find.text('Ko Aung'),
        300,
        scrollable: find.byType(Scrollable).last,
      );

      expect(find.text('Managers'), findsOneWidget);
      expect(find.text('No managers'), findsNothing);
      // In the order the API sends them.
      expect(
        tester.getTopLeft(find.text('Ma Hla')).dy,
        lessThan(tester.getTopLeft(find.text('Ko Aung')).dy),
      );
    });
  }

  testWidgets('a long manager name fits in the Managers section', (
    tester,
  ) async {
    usePhoneScreen(tester);
    const long = 'Daw Khin Thandar Aung Myint Myat Moe Hnin Wai Phyu';
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson(managers: [long]));
    await openHlaing(tester, api);
    await tester.scrollUntilVisible(
      find.text(long),
      300,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.text(long), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a station with no managers reads "No managers"', (tester) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson());
    await openHlaing(tester, api);
    await tester.scrollUntilVisible(
      find.text('No managers'),
      300,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.text('Managers'), findsOneWidget);
  });

  testWidgets('saving a user reloads station detail, so its managers stay '
      'current', (tester) async {
    final koAung = {
      'id': 50,
      'name': 'Ko Aung',
      'email': 'ka@gmail.com',
      'phone': '09111222333',
      'role': 'manager',
      'status': 'active',
      'address': null,
      'stations': [
        {'id': 1, 'name': 'Hlaing Station'},
      ],
    };
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson())
      ..on('GET', '/users', 200, pageJson([koAung]))
      ..on('GET', '/users/50', 200, envelope(koAung))
      ..on('PATCH', '/users/50', 200, envelope(koAung));
    await openHlaing(tester, api);
    expect(api.sent('GET', '/stations/1'), hasLength(1));

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Users'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ko Aung'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    api.on('GET', '/stations/1', 200, stationDetailJson(managers: ['Ko Aung']));
    // The form's list, not a text field's own scrollable.
    final form = find
        .ancestor(of: fieldLabelled('Name'), matching: find.byType(Scrollable))
        .first;
    await tester.drag(form, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(api.sent('PATCH', '/users/50'), hasLength(1));

    await tester.tap(find.text('Stations').last);
    await tester.pumpAndSettle();
    expect(api.sent('GET', '/stations/1'), hasLength(2));
    await tester.scrollUntilVisible(
      find.text('Ko Aung'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('No managers'), findsNothing);
  });

  for (final (change, buttons) in [
    ('making a manager inactive', ['Make inactive']),
    ('deleting a manager', ['Delete user', 'Delete']),
  ]) {
    testWidgets('$change reloads station detail, so its managers stay '
        'current', (tester) async {
      final koAung = {
        'id': 50,
        'name': 'Ko Aung',
        'email': 'ka@gmail.com',
        'phone': '09111222333',
        'role': 'manager',
        'status': 'active',
        'address': null,
        'stations': [
          {'id': 1, 'name': 'Hlaing Station'},
        ],
      };
      final api = stationsApi()
        ..on(
          'GET',
          '/stations/1',
          200,
          stationDetailJson(managers: ['Ko Aung']),
        )
        ..on('GET', '/users', 200, pageJson([koAung]))
        ..on('GET', '/users/50', 200, envelope(koAung))
        ..on(
          'PATCH',
          '/users/50',
          200,
          envelope({...koAung, 'status': 'inactive'}),
        )
        ..on('DELETE', '/users/50', 200, envelope(null));
      await openHlaing(tester, api);
      expect(api.sent('GET', '/stations/1'), hasLength(1));

      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Users'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ko Aung'));
      await tester.pumpAndSettle();
      api.on('GET', '/stations/1', 200, stationDetailJson());
      for (final button in buttons) {
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('Stations').last);
      await tester.pumpAndSettle();
      expect(api.sent('GET', '/stations/1'), hasLength(2));
      await tester.scrollUntilVisible(
        find.text('No managers'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Ko Aung'), findsNothing);
    });
  }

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

    // No managerIds: Station Access is set from the manager's side only.
    expect(api.sent('PATCH', '/stations/1').single.data, {
      'name': 'Hlaing Main',
      'phone': '09444555666',
      'address': 'Insein Rd',
    });
    expect(api.sent('GET', '/options/managers'), isEmpty);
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

  testWidgets('the Stations tab has no search box', (tester) async {
    final api = stationsApi();
    await openStations(tester, api);

    expect(find.byType(SearchBar), findsNothing);
    expect(lastListQuery(api), isNot(contains('search')));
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
        pageJson([
          for (var i = 1; i <= 20; i++)
            stationRow(i, 'Station ${'$i'.padLeft(2, '0')}'),
        ], nextPage: 2),
      )
      ..on(
        'GET',
        '/stations',
        200,
        pageJson([stationRow(21, 'Station 21')], page: 2),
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
    api.on(
      'GET',
      '/stations',
      200,
      pageJson([stationRow(1, 'Hlaing Station')]),
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Hlaing Station'), findsOneWidget);
  });

  Map<String, Object?> newStationJson() => envelope({
    'id': 3,
    'companyId': 7,
    'name': 'Insein Station',
    'phone': '09777888999',
    'address': null,
    'fuelTanks': <Object?>[],
  });

  testWidgets('an owner adds a station and lands on its detail', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('POST', '/stations', 201, newStationJson())
      ..on('GET', '/stations/3', 200, newStationJson());
    await openStations(tester, api);
    final listLoads = api.sent('GET', '/stations').length;
    final pickerLoads = api.sent('GET', '/options/stations').length;

    await tester.tap(find.byTooltip('Add station'));
    await tester.pumpAndSettle();
    await tester.enterText(fieldLabelled('Name'), 'Insein Station');
    await tester.enterText(fieldLabelled('Phone'), '09777888999');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // No companyId: the API takes it from the signed-in owner. No
    // managerIds: Station Access is set from the manager's side only.
    expect(api.sent('POST', '/stations').single.data, {
      'name': 'Insein Station',
      'phone': '09777888999',
      'address': '',
    });
    expect(api.sent('GET', '/options/managers'), isEmpty);
    expect(find.text('Station added.'), findsOneWidget);
    // On the new station's detail, ready for "Add fuel tank".
    expect(find.text('Insein Station'), findsWidgets);
    expect(find.byTooltip('Add fuel tank'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(api.sent('GET', '/stations').length, greaterThan(listLoads));
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(
      api.sent('GET', '/options/stations').length,
      greaterThan(pickerLoads),
    );
  });

  testWidgets('a rejected new station shows the reason under its field', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('POST', '/stations', 400, {
        'message': 'Validation failed.',
        'errors': {
          'name': ['The name field is required.'],
        },
      });
    await openStations(tester, api);

    await tester.tap(find.byTooltip('Add station'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    TextField field(String label) => tester.widget(fieldLabelled(label));
    expect(field('Name').decoration?.errorText, 'The name field is required.');
    expect(find.text('Station added.'), findsNothing);
  });

  testWidgets('a manager sees no add station', (tester) async {
    final api = stationsApi()
      ..on('GET', '/auth/me', 200, meJson(role: 'manager'));
    await openStations(tester, api);

    expect(find.text('Hlaing Station'), findsOneWidget);
    expect(find.byTooltip('Add station'), findsNothing);
  });

  Future<void> chooseDeleteStation(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Station actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete station'));
    await tester.pumpAndSettle();
  }

  Future<void> confirmDeleteStation(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('an owner deletes a station with no fuel tanks, asked first', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson(withTanks: false))
      ..on('DELETE', '/stations/1', 200, envelope(null));
    await openHlaing(tester, api);

    await chooseDeleteStation(tester);
    expect(
      find.text(
        'Delete Hlaing Station? This can\'t be undone. Its transactions stay.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.sent('DELETE', '/stations/1'), isEmpty);

    await chooseDeleteStation(tester);
    final listLoads = api.sent('GET', '/stations').length;
    final pickerLoads = api.sent('GET', '/options/stations').length;
    api.on(
      'GET',
      '/stations',
      200,
      pageJson([stationRow(2, 'Mayangone Station', tanks: 1, pumps: 1)]),
    );
    await confirmDeleteStation(tester);

    expect(api.sent('DELETE', '/stations/1'), hasLength(1));
    expect(find.text('Station deleted.'), findsOneWidget);
    // Back on the station list, without the deleted station.
    expect(find.widgetWithText(AppBar, 'Stations'), findsOneWidget);
    expect(api.sent('GET', '/stations').length, greaterThan(listLoads));
    expect(find.text('Hlaing Station'), findsNothing);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(
      api.sent('GET', '/options/stations').length,
      greaterThan(pickerLoads),
    );
  });

  for (final (left, reason) in [
    (
      'fuel tanks',
      'Fuel tanks left at this station: 2. Delete them before deleting the '
          'station.',
    ),
    (
      'employees',
      'Employees left at this station: 2. Move them to another station or '
          'delete them before deleting the station.',
    ),
  ]) {
    testWidgets('a station with $left shows the server\'s reason unchanged', (
      tester,
    ) async {
      final api = stationsApi()
        ..on('GET', '/stations/1', 200, stationDetailJson())
        ..on('DELETE', '/stations/1', 400, {
          'message': 'Validation failed.',
          'errors': {
            'station': [reason],
          },
        });
      await openHlaing(tester, api);

      await chooseDeleteStation(tester);
      await confirmDeleteStation(tester);

      expect(find.text('Can\'t delete station'), findsOneWidget);
      expect(find.text(reason), findsOneWidget);
      expect(find.text('Station deleted.'), findsNothing);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      // Still on its detail.
      expect(find.widgetWithText(AppBar, 'Hlaing Station'), findsOneWidget);
    });
  }

  testWidgets('a station already deleted elsewhere says so and leaves', (
    tester,
  ) async {
    final api = stationsApi()
      ..on('GET', '/stations/1', 200, stationDetailJson(withTanks: false))
      ..on('DELETE', '/stations/1', 404, {'message': 'Station not found.'});
    await openHlaing(tester, api);

    await chooseDeleteStation(tester);
    await confirmDeleteStation(tester);

    expect(find.text('This station no longer exists.'), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Stations'), findsOneWidget);
  });

  testWidgets(
    'deleting the station Home is showing puts Home on all stations',
    (tester) async {
      final api = stationsApi()
        ..on(
          'GET',
          '/options/stations',
          200,
          envelope([
            {'id': 1, 'name': 'Hlaing Station'},
          ]),
        )
        ..on('GET', '/stations/1', 200, stationDetailJson(withTanks: false))
        ..on('DELETE', '/stations/1', 200, envelope(null));
      await pumpApp(
        tester,
        api: api,
        tokens: InMemoryTokenStore(signedInTokens),
      );
      await tester.tap(find.text('All stations'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hlaing Station').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Stations'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hlaing Station'));
      await tester.pumpAndSettle();
      api.on('GET', '/options/stations', 200, envelope(<Object?>[]));
      await chooseDeleteStation(tester);
      await confirmDeleteStation(tester);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      expect(find.text('All stations'), findsOneWidget);
      expect(
        api.sent('GET', '/transactions/summary').last.uri.queryParameters,
        isNot(contains('stationId')),
      );
    },
  );

  testWidgets('a manager sees no delete station', (tester) async {
    final api = stationsApi()
      ..on('GET', '/auth/me', 200, meJson(role: 'manager'))
      ..on('GET', '/stations/1', 200, stationDetailJson(withTanks: false));
    await openHlaing(tester, api);

    expect(find.byTooltip('Edit station'), findsOneWidget);
    expect(find.byTooltip('Station actions'), findsNothing);
    expect(find.text('Delete station'), findsNothing);
  });

  testWidgets('an owner sees add and delete station, with a long name', (
    tester,
  ) async {
    const long = 'Shwe Pyi Thar Industrial Zone Number Three Fuel Station';
    final api = stationsApi()
      ..on('GET', '/stations', 200, pageJson([stationRow(1, long)]))
      ..on('GET', '/stations/1', 200, stationDetailJson(name: long));
    await openStations(tester, api);
    expect(
      find.widgetWithIcon(FloatingActionButton, Icons.add),
      findsOneWidget,
    );
    expect(find.byTooltip('Add station'), findsOneWidget);

    await tester.tap(find.text(long));
    await tester.pumpAndSettle();
    await chooseDeleteStation(tester);

    expect(
      find.text('Delete $long? This can\'t be undone. Its transactions stay.'),
      findsOneWidget,
    );
  });
}
