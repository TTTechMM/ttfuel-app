import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/transactions.dart' show choose;

const yangonNorth = {'id': 1, 'name': 'Yangon North'};
const mandalay = {'id': 2, 'name': 'Mandalay'};
const longStation = {
  'id': 3,
  'name': 'Shwe Pyi Thar Industrial Zone Number Three Fuel Station',
};
const longStation2 = {
  'id': 4,
  'name': 'Hlaing Thar Yar Township Ward Seven Riverside Fuel Station',
};

/// `GET /options/stations` offering [stations].
Map<String, Object?> stationOptions(List<Object?> stations) =>
    envelope(stations);

/// A user in `GET /users` or `GET /users/:id`. An employee belongs to
/// [station] (Yangon North unless given; `null` for a legacy record); a
/// manager runs [stations] (Yangon North unless given).
Map<String, Object?> userJson(
  int id,
  String name, {
  String role = 'employee',
  String status = 'active',
  String? email,
  String? phone = '09111222333',
  Object? station = yangonNorth,
  List<Object?> stations = const [yangonNorth],
}) => {
  'id': id,
  'name': name,
  'email': email,
  'phone': phone,
  'role': role,
  'status': status,
  'address': null,
  if (role == 'employee') 'station': station,
  if (role == 'manager') 'stations': stations,
  'companyId': 7,
  'createdAt': '2026-11-01T10:00:00+06:30',
  'updatedAt': '2026-11-01T10:00:00+06:30',
};

Map<String, Object?> usersPage(List<Object?> users, {int? nextPage}) => {
  'message': 'OK',
  'data': users,
  'meta': {
    'totalItems': users.length,
    'totalPages': nextPage ?? 1,
    'page': nextPage == null ? 1 : nextPage - 1,
    'size': 20,
    'nextPage': nextPage,
    'previousPage': null,
  },
};

void main() {
  FakeApi signedInAs(String role) => FakeApi()
    ..on('POST', '/auth/refresh', 200, renewedTokenJson)
    ..on('GET', '/auth/me', 200, meJson(role: role))
    // Home loads first; it isn't under test here.
    ..on('GET', '/transactions/summary', 200, envelope(null))
    ..on(
      'GET',
      '/options/stations',
      200,
      stationOptions([yangonNorth, mandalay]),
    );

  InputDecorator decoratorOf(WidgetTester tester, String label) =>
      tester.widget(
        find
            .ancestor(
              of: find.text(label),
              matching: find.byType(InputDecorator),
            )
            .first,
      );

  /// Scrolls the form to [finder] (up when [up]) and taps it.
  Future<void> scrollToAndTap(
    WidgetTester tester,
    Finder finder, {
    bool up = false,
  }) async {
    await tester.scrollUntilVisible(
      finder,
      up ? -200 : 200,
      // The form's list, not a text field's own scrollable.
      scrollable: find
          .ancestor(
            of: fieldLabelled('Name'),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Scrolls the form down to the field labelled [label] and types [text].
  Future<void> enterBelow(
    WidgetTester tester,
    String label,
    String text,
  ) async {
    await tester.scrollUntilVisible(
      fieldLabelled(label),
      200,
      scrollable: find
          .ancestor(
            of: fieldLabelled('Name'),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.enterText(fieldLabelled(label), text);
  }

  Future<void> tapChip(WidgetTester tester, String label) =>
      scrollToAndTap(tester, find.widgetWithText(FilterChip, label));

  Future<void> chooseRole(WidgetTester tester, String role) =>
      scrollToAndTap(tester, find.text(role), up: true);

  Future<void> save(WidgetTester tester) =>
      scrollToAndTap(tester, find.text('Save'));

  Future<void> openUsers(WidgetTester tester, FakeApi api) async {
    await pumpApp(tester, api: api, tokens: InMemoryTokenStore(signedInTokens));
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Users'));
    await tester.pumpAndSettle();
  }

  testWidgets('an owner sees managers and employees with their status', (
    tester,
  ) async {
    final api = signedInAs('owner')
      ..on(
        'GET',
        '/users',
        200,
        usersPage([
          userJson(2, 'Kyaw Kyaw', role: 'manager', email: 'kk@gmail.com'),
          userJson(3, 'Mya Mya', status: 'inactive'),
        ]),
      );
    await openUsers(tester, api);

    expect(find.text('Kyaw Kyaw'), findsOneWidget);
    expect(find.text('Mya Mya'), findsOneWidget);
    expect(find.textContaining('Manager'), findsOneWidget);
    expect(find.textContaining('Employee'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Inactive'), findsOneWidget);
  });

  testWidgets('employee rows and detail show their station, or No station', (
    tester,
  ) async {
    final legacy = userJson(4, 'Hla Hla', station: null, phone: '09444');
    final api = signedInAs('owner')
      ..on(
        'GET',
        '/users',
        200,
        usersPage([
          userJson(3, 'Mya Mya', station: mandalay, phone: '09333'),
          legacy,
        ]),
      )
      ..on(
        'GET',
        '/users/3',
        200,
        envelope(userJson(3, 'Mya Mya', station: mandalay, phone: '09333')),
      )
      ..on('GET', '/users/4', 200, envelope(legacy));
    await openUsers(tester, api);

    expect(find.text('Employee · Mandalay · 09333'), findsOneWidget);
    expect(find.text('Employee · No station · 09444'), findsOneWidget);

    await tester.tap(find.text('Mya Mya'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Station'), findsOneWidget);
    expect(find.text('Mandalay'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hla Hla'));
    await tester.pumpAndSettle();
    expect(find.text('No station'), findsOneWidget);
  });

  testWidgets('manager rows and detail show their stations, or No stations', (
    tester,
  ) async {
    final both = userJson(
      2,
      'Ko Ko',
      role: 'manager',
      phone: '09222',
      stations: [yangonNorth, mandalay],
    );
    final none = userJson(
      5,
      'Aung Aung',
      role: 'manager',
      phone: '09555',
      stations: [],
    );
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([both, none]))
      ..on('GET', '/users/2', 200, envelope(both))
      ..on('GET', '/users/5', 200, envelope(none));
    await openUsers(tester, api);

    expect(
      find.text('Manager · Yangon North, Mandalay · 09222'),
      findsOneWidget,
    );
    expect(find.text('Manager · No stations · 09555'), findsOneWidget);

    await tester.tap(find.text('Ko Ko'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Stations'), findsOneWidget);
    expect(find.text('Yangon North\nMandalay'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aung Aung'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Stations'), findsOneWidget);
    expect(find.text('No stations'), findsOneWidget);
  });

  testWidgets('long station names fit on Users rows, the filter and detail', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final long = longStation['name']! as String;
    final long2 = longStation2['name']! as String;
    final manager = userJson(
      2,
      'Ko Ko',
      role: 'manager',
      phone: '09222',
      stations: [longStation, longStation2],
    );
    final api = signedInAs('owner')
      ..on(
        'GET',
        '/options/stations',
        200,
        stationOptions([longStation, longStation2]),
      )
      ..on(
        'GET',
        '/users',
        200,
        usersPage([manager, userJson(3, 'Mya Mya', station: longStation)]),
      )
      ..on('GET', '/users/2', 200, envelope(manager));
    await openUsers(tester, api);

    // One line each, cut short rather than overflowing.
    final row = tester.widget<Text>(
      find.text('Manager · $long, $long2 · 09222'),
    );
    expect(row.maxLines, 1);
    expect(row.overflow, TextOverflow.ellipsis);
    expect(find.text('Employee · $long · 09111222333'), findsOneWidget);

    await choose(tester, 'All stations', long2);
    expect(api.sent('GET', '/users').last.queryParameters['stationId'], 4);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Ko Ko'));
    await tester.pumpAndSettle();
    expect(find.text('$long\n$long2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a manager sees the employees the API returns', (tester) async {
    final api = signedInAs('manager')
      ..on('GET', '/users', 200, usersPage([userJson(3, 'Mya Mya')]));
    await openUsers(tester, api);

    expect(find.text('Mya Mya'), findsOneWidget);
    expect(find.textContaining('Employee'), findsOneWidget);
    expect(find.textContaining('Manager'), findsNothing);
  });

  testWidgets('searching asks the API for matching users', (tester) async {
    final api = signedInAs('owner')
      ..on(
        'GET',
        '/users',
        200,
        usersPage([userJson(3, 'Mya Mya'), userJson(4, 'Hla Hla')]),
      );
    await openUsers(tester, api);
    api.on('GET', '/users', 200, usersPage([userJson(4, 'Hla Hla')]));

    await tester.enterText(
      find.widgetWithText(TextField, 'Search by name, email or phone'),
      'hla',
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(api.sent('GET', '/users').last.queryParameters['search'], 'hla');
    expect(find.text('Mya Mya'), findsNothing);
    expect(find.text('Hla Hla'), findsOneWidget);
  });

  testWidgets('the station filter asks for one station, or all of them', (
    tester,
  ) async {
    final api = signedInAs('owner')
      ..on(
        'GET',
        '/users',
        200,
        usersPage([userJson(3, 'Mya Mya'), userJson(4, 'Hla Hla')]),
      );
    await openUsers(tester, api);

    expect(find.text('All stations'), findsOneWidget);
    expect(
      api.sent('GET', '/users').last.queryParameters,
      isNot(contains('stationId')),
    );

    api.on('GET', '/users', 200, usersPage([userJson(4, 'Hla Hla')]));
    await choose(tester, 'All stations', 'Mandalay');

    expect(api.sent('GET', '/users').last.queryParameters['stationId'], 2);
    expect(find.text('Mya Mya'), findsNothing);
    expect(find.text('Hla Hla'), findsOneWidget);

    await choose(tester, 'Mandalay', 'All stations');

    expect(
      api.sent('GET', '/users').last.queryParameters,
      isNot(contains('stationId')),
    );
  });

  testWidgets('the station filter and search combine in one request', (
    tester,
  ) async {
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([userJson(4, 'Hla Hla')]));
    await openUsers(tester, api);

    await choose(tester, 'All stations', 'Yangon North');
    await tester.enterText(
      find.widgetWithText(TextField, 'Search by name, email or phone'),
      'hla',
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    final query = api.sent('GET', '/users').last.queryParameters;
    expect(query['search'], 'hla');
    expect(query['stationId'], 1);
  });

  testWidgets('a manager offered one station sees no station filter', (
    tester,
  ) async {
    final api = signedInAs('manager')
      ..on('GET', '/options/stations', 200, stationOptions([yangonNorth]))
      ..on('GET', '/users', 200, usersPage([userJson(3, 'Mya Mya')]));
    await openUsers(tester, api);

    expect(find.text('Mya Mya'), findsOneWidget);
    expect(find.text('All stations'), findsNothing);
    expect(find.widgetWithText(InputDecorator, 'Station'), findsNothing);
  });

  testWidgets('scrolling to the end loads the next page', (tester) async {
    final api = signedInAs('owner')
      ..once(
        'GET',
        '/users',
        200,
        usersPage([
          for (var i = 1; i <= 20; i++) userJson(100 + i, 'User $i'),
        ], nextPage: 2),
      )
      ..on('GET', '/users', 200, usersPage([userJson(200, 'Zaw Zaw')]));
    await openUsers(tester, api);

    expect(api.sent('GET', '/users').single.queryParameters['page'], 1);

    await tester.scrollUntilVisible(
      find.text('Zaw Zaw'),
      300,
      scrollable: find.byType(Scrollable).last,
    );

    expect(api.sent('GET', '/users').last.queryParameters['page'], 2);
    expect(find.text('Zaw Zaw'), findsOneWidget);
  });

  Future<void> openAddUser(WidgetTester tester, FakeApi api) async {
    await openUsers(tester, api);
    await tester.tap(find.text('Add user'));
    await tester.pumpAndSettle();
  }

  testWidgets('a manager adds an employee, with no role choice, at the only '
      'station they run', (tester) async {
    final api = signedInAs('manager')
      ..on('GET', '/options/stations', 200, stationOptions([yangonNorth]))
      ..on('GET', '/users', 200, usersPage([]))
      ..on(
        'POST',
        '/users',
        201,
        envelope(userJson(9, 'Thida', phone: '09444555666')),
      );
    await openAddUser(tester, api);

    expect(find.text('Role'), findsNothing);
    expect(find.text('Manager'), findsNothing);
    expect(find.byType(FilterChip), findsNothing);
    expect(fieldLabelled('Email'), findsNothing);
    expect(fieldLabelled('Password'), findsNothing);
    final phone = tester.widget<TextField>(fieldLabelled('Phone'));
    expect(phone.decoration?.hintText, '09…');

    await tester.enterText(fieldLabelled('Name'), 'Thida');
    await tester.enterText(fieldLabelled('Phone'), '09444555666');
    await tester.enterText(fieldLabelled('Address'), 'Yangon');
    api.on(
      'GET',
      '/users',
      200,
      usersPage([userJson(9, 'Thida', phone: '09444555666')]),
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('POST', '/users').single.data, {
      'name': 'Thida',
      'role': 'employee',
      'phone': '09444555666',
      'address': 'Yangon',
      'stationId': 1,
    });
    expect(find.text('User added.'), findsOneWidget);
    expect(find.text('Thida'), findsOneWidget);
  });

  testWidgets('an owner adds an employee at a station they choose, without '
      'email or password', (tester) async {
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([]))
      ..on('POST', '/users', 201, envelope(userJson(9, 'Thida')));
    await openAddUser(tester, api);

    expect(find.text('Role'), findsOneWidget);
    expect(fieldLabelled('Email'), findsNothing);
    expect(fieldLabelled('Password'), findsNothing);

    expect(decoratorOf(tester, 'Station').decoration.labelText, 'Station');
    expect(find.text('Yangon North'), findsNothing);

    await tester.enterText(fieldLabelled('Name'), 'Thida');
    await tester.enterText(fieldLabelled('Phone'), '09444555666');
    await choose(tester, 'Station', 'Mandalay');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('POST', '/users').single.data, {
      'name': 'Thida',
      'role': 'employee',
      'phone': '09444555666',
      'address': '',
      'stationId': 2,
    });
  });

  testWidgets('an owner adds a manager with email, password and the stations '
      'they run', (tester) async {
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([]))
      ..on(
        'POST',
        '/users',
        201,
        envelope(userJson(9, 'Ko Ko', role: 'manager')),
      );
    await openAddUser(tester, api);

    await tester.tap(find.text('Manager'));
    await tester.pumpAndSettle();
    expect(fieldLabelled('Email'), findsOneWidget);
    expect(fieldLabelled('Password'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ListView),
        matching: find.text('Stations'),
      ),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilterChip, 'Yangon North'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Mandalay'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<int>), findsNothing);

    await tester.enterText(fieldLabelled('Name'), 'Ko Ko');
    await tester.enterText(fieldLabelled('Email'), 'koko@gmail.com');
    await tester.enterText(fieldLabelled('Phone'), '09777888999');
    await tester.enterText(fieldLabelled('Address'), 'Mandalay');
    await tester.enterText(fieldLabelled('Password'), 'secret123');
    await tapChip(tester, 'Yangon North');
    await enterBelow(tester, 'Confirm password', 'secret123');
    await tapChip(tester, 'Mandalay');
    await save(tester);

    expect(api.sent('POST', '/users').single.data, {
      'name': 'Ko Ko',
      'role': 'manager',
      'email': 'koko@gmail.com',
      'phone': '09777888999',
      'address': 'Mandalay',
      'password': 'secret123',
      'stationIds': [1, 2],
    });
    expect(find.text('User added.'), findsOneWidget);
  });

  testWidgets('adding a manager checks the password is 8 characters and '
      'confirmed before sending anything', (tester) async {
    final api = signedInAs('owner')..on('GET', '/users', 200, usersPage([]));
    await openAddUser(tester, api);
    await tester.tap(find.text('Manager'));
    await tester.pumpAndSettle();

    await tester.enterText(fieldLabelled('Name'), 'Ko Ko');
    await tester.enterText(fieldLabelled('Email'), 'koko@gmail.com');
    await tester.enterText(fieldLabelled('Password'), 'secret1');
    await tapChip(tester, 'Yangon North');
    await enterBelow(tester, 'Confirm password', 'secret2');
    await save(tester);

    expect(api.sent('POST', '/users'), isEmpty);
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    expect(find.text('The passwords do not match.'), findsOneWidget);
  });

  testWidgets("long station names fit in the user form's pickers", (
    tester,
  ) async {
    usePhoneScreen(tester);
    final long = longStation['name']! as String;
    final long2 = longStation2['name']! as String;
    final api = signedInAs('owner')
      ..on(
        'GET',
        '/options/stations',
        200,
        stationOptions([longStation, longStation2]),
      )
      ..on('GET', '/users', 200, usersPage([]));
    await openAddUser(tester, api);

    await choose(tester, 'Station', long2);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Manager'));
    await tester.pumpAndSettle();
    await tapChip(tester, long);
    await tapChip(tester, long2);
    expect(find.widgetWithText(FilterChip, long), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('server field errors show under their fields', (tester) async {
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([]))
      ..on('POST', '/users', 400, {
        'message': 'Validation failed.',
        'errors': {
          'phone': ['The phone must start with 09.'],
          'password': ['The password field is required.'],
          'stationIds': ['Choose at least one station.'],
        },
      });
    await openAddUser(tester, api);

    await tester.tap(find.text('Manager'));
    await tester.pumpAndSettle();
    await tester.enterText(fieldLabelled('Name'), 'Ko Ko');
    await tester.enterText(fieldLabelled('Phone'), '+959777888999');
    await save(tester);

    final phone = tester.widget<TextField>(fieldLabelled('Phone'));
    expect(phone.decoration?.errorText, 'The phone must start with 09.');
    final password = tester.widget<TextField>(fieldLabelled('Password'));
    expect(password.decoration?.errorText, 'The password field is required.');
    expect(api.sent('POST', '/users').single.data['stationIds'], isEmpty);
    expect(
      tester.getTopLeft(find.text('Choose at least one station.')).dy,
      greaterThan(
        tester.getBottomLeft(find.widgetWithText(FilterChip, 'Mandalay')).dy,
      ),
    );
    expect(find.text('+959777888999'), findsOneWidget);
    expect(find.text('User added.'), findsNothing);
  });

  testWidgets('the users list offers Retry when offline', (tester) async {
    final api = signedInAs('owner')..offline('GET', '/users');
    await openUsers(tester, api);

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
    api.on('GET', '/users', 200, usersPage([userJson(3, 'Mya Mya')]));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Mya Mya'), findsOneWidget);
  });

  Future<void> openUser(WidgetTester tester, FakeApi api, String name) async {
    await openUsers(tester, api);
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  testWidgets('editing a user sends their changed details, with the station '
      'they belong to', (tester) async {
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([userJson(3, 'Mya Mya')]))
      ..on('GET', '/users/3', 200, envelope(userJson(3, 'Mya Mya')))
      ..on('PATCH', '/users/3', 200, envelope(userJson(3, 'Mya Mya Win')));
    await openUser(tester, api, 'Mya Mya');

    expect(find.text('09111222333'), findsOneWidget);
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(fieldLabelled('Email'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(DropdownButtonFormField<int>),
        matching: find.text('Yangon North'),
      ),
      findsOneWidget,
    );
    await tester.enterText(fieldLabelled('Name'), 'Mya Mya Win');
    await tester.enterText(fieldLabelled('Address'), 'Bago');
    api.on('GET', '/users/3', 200, envelope(userJson(3, 'Mya Mya Win')));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('PATCH', '/users/3').single.data, {
      'name': 'Mya Mya Win',
      'role': 'employee',
      'phone': '09111222333',
      'address': 'Bago',
      'stationId': 1,
    });
    expect(find.text('Saved.'), findsOneWidget);
    expect(find.text('Mya Mya Win'), findsOneWidget);
  });

  testWidgets('editing a manager starts from the stations they run, keeps '
      'their password when left blank, and server field errors show under '
      'fields', (tester) async {
    final manager = userJson(
      2,
      'Ko Ko',
      role: 'manager',
      email: 'kk@gmail.com',
    );
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([manager]))
      ..on('GET', '/users/2', 200, envelope(manager))
      ..on('PATCH', '/users/2', 400, {
        'message': 'Validation failed.',
        'errors': {
          'email': ['The email has already been taken.'],
        },
      });
    await openUser(tester, api, 'Ko Ko');
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();

    bool chipSelected(String label) => tester
        .widget<FilterChip>(find.widgetWithText(FilterChip, label))
        .selected;
    expect(chipSelected('Yangon North'), isTrue);
    expect(chipSelected('Mandalay'), isFalse);

    await tester.enterText(fieldLabelled('Email'), 'taken@gmail.com');
    await save(tester);

    expect(api.sent('PATCH', '/users/2').single.data, {
      'name': 'Ko Ko',
      'role': 'manager',
      'email': 'taken@gmail.com',
      'phone': '09111222333',
      'address': '',
      'stationIds': [1],
    });
    final email = tester.widget<TextField>(fieldLabelled('Email'));
    expect(email.decoration?.errorText, 'The email has already been taken.');
    expect(find.text('Saved.'), findsNothing);
  });

  testWidgets('editing in a new password with a blank confirm shows only the '
      'mismatch and sends nothing', (tester) async {
    final manager = userJson(
      2,
      'Ko Ko',
      role: 'manager',
      email: 'kk@gmail.com',
    );
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([manager]))
      ..on('GET', '/users/2', 200, envelope(manager));
    await openUser(tester, api, 'Ko Ko');
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();

    await enterBelow(tester, 'Password', 'new-password');
    await save(tester);

    expect(api.sent('PATCH', '/users/2'), isEmpty);
    expect(find.text('The passwords do not match.'), findsOneWidget);
    expect(find.text('Use at least 8 characters.'), findsNothing);
  });

  testWidgets('editing an employee with no station starts the select empty, '
      'and the API refusal shows under it', (tester) async {
    final legacy = userJson(3, 'Mya Mya', station: null);
    final api = signedInAs('owner')
      ..on('GET', '/options/stations', 200, stationOptions([yangonNorth]))
      ..on('GET', '/users', 200, usersPage([legacy]))
      ..on('GET', '/users/3', 200, envelope(legacy))
      ..on('PATCH', '/users/3', 400, {
        'message': 'Validation failed.',
        'errors': {
          'stationId': ['The station field is required.'],
        },
      });
    await openUser(tester, api, 'Mya Mya');
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Yangon North'), findsNothing);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('PATCH', '/users/3').single.data, {
      'name': 'Mya Mya',
      'role': 'employee',
      'phone': '09111222333',
      'address': '',
      'stationId': null,
    });
    expect(
      decoratorOf(tester, 'Station').decoration.errorText,
      'The station field is required.',
    );
    expect(find.text('Saved.'), findsNothing);
  });

  testWidgets('switching roles keeps each role\'s station choice, and a save '
      'sends only the current role\'s', (tester) async {
    final employee = userJson(3, 'Mya Mya', station: mandalay);
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([employee]))
      ..on('GET', '/users/3', 200, envelope(employee))
      ..on(
        'PATCH',
        '/users/3',
        200,
        envelope(userJson(3, 'Mya Mya', role: 'manager')),
      );
    await openUser(tester, api, 'Mya Mya');
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();

    bool chipSelected(String label) => tester
        .widget<FilterChip>(find.widgetWithText(FilterChip, label))
        .selected;
    Finder employeeStation(String name) => find.descendant(
      of: find.byType(DropdownButtonFormField<int>),
      matching: find.text(name),
    );

    // An employee made a manager starts with no stations.
    await chooseRole(tester, 'Manager');
    expect(find.byType(DropdownButtonFormField<int>), findsNothing);
    expect(chipSelected('Yangon North'), isFalse);
    expect(chipSelected('Mandalay'), isFalse);
    await tapChip(tester, 'Yangon North');

    await chooseRole(tester, 'Employee');
    expect(find.byType(FilterChip), findsNothing);
    expect(employeeStation('Mandalay'), findsOneWidget);

    await chooseRole(tester, 'Manager');
    expect(chipSelected('Yangon North'), isTrue);
    expect(chipSelected('Mandalay'), isFalse);

    await tester.enterText(fieldLabelled('Email'), 'mm@gmail.com');
    await save(tester);

    expect(api.sent('PATCH', '/users/3').single.data, {
      'name': 'Mya Mya',
      'role': 'manager',
      'email': 'mm@gmail.com',
      'phone': '09111222333',
      'address': '',
      'stationIds': [1],
    });
  });

  testWidgets('a manager switched to employee sends only the employee\'s '
      'station', (tester) async {
    final manager = userJson(
      2,
      'Ko Ko',
      role: 'manager',
      email: 'kk@gmail.com',
      stations: [yangonNorth, mandalay],
    );
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([manager]))
      ..on('GET', '/users/2', 200, envelope(manager))
      ..on('PATCH', '/users/2', 200, envelope(userJson(2, 'Ko Ko')));
    await openUser(tester, api, 'Ko Ko');
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();

    await chooseRole(tester, 'Employee');
    await choose(tester, 'Station', 'Mandalay');
    await save(tester);

    expect(api.sent('PATCH', '/users/2').single.data, {
      'name': 'Ko Ko',
      'role': 'employee',
      'phone': '09111222333',
      'address': '',
      'stationId': 2,
    });
  });

  testWidgets('making a user inactive, then active again', (tester) async {
    final api = signedInAs('manager')
      ..on('GET', '/users', 200, usersPage([userJson(3, 'Mya Mya')]))
      ..on('GET', '/users/3', 200, envelope(userJson(3, 'Mya Mya')))
      ..once(
        'PATCH',
        '/users/3',
        200,
        envelope(userJson(3, 'Mya Mya', status: 'inactive')),
      )
      ..once('PATCH', '/users/3', 200, envelope(userJson(3, 'Mya Mya')));
    await openUser(tester, api, 'Mya Mya');

    expect(find.text('Active'), findsOneWidget);
    await tester.tap(find.text('Make inactive'));
    await tester.pumpAndSettle();

    expect(api.sent('PATCH', '/users/3').single.data, {'status': 'inactive'});
    expect(find.text('Mya Mya is now inactive.'), findsOneWidget);
    expect(find.text('Inactive'), findsOneWidget);

    await tester.tap(find.text('Make active'));
    await tester.pumpAndSettle();

    expect(api.sent('PATCH', '/users/3').last.data, {'status': 'active'});
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Make inactive'), findsOneWidget);
  });

  testWidgets('deleting a user asks first, then returns to the list', (
    tester,
  ) async {
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([userJson(3, 'Mya Mya')]))
      ..on('GET', '/users/3', 200, envelope(userJson(3, 'Mya Mya')))
      ..on('DELETE', '/users/3', 200, envelope(null));
    await openUser(tester, api, 'Mya Mya');

    await tester.tap(find.text('Delete user'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Delete Mya Mya?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.sent('DELETE', '/users/3'), isEmpty);

    api.on('GET', '/users', 200, usersPage([]));
    await tester.tap(find.text('Delete user'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(api.sent('DELETE', '/users/3'), hasLength(1));
    expect(find.text('User deleted.'), findsOneWidget);
    expect(find.text('No users'), findsOneWidget);
    expect(find.text('Mya Mya'), findsNothing);
  });

  testWidgets('a user who is gone shows a not-found message', (tester) async {
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([userJson(3, 'Mya Mya')]))
      ..on('GET', '/users/3', 404, {'message': 'Not Found'});
    await openUser(tester, api, 'Mya Mya');

    expect(
      find.text("This user no longer exists, or isn't yours to manage."),
      findsOneWidget,
    );
    expect(find.byTooltip('Edit'), findsNothing);
  });

  testWidgets('a change to a user who is gone shows a not-found message', (
    tester,
  ) async {
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([userJson(3, 'Mya Mya')]))
      ..on('GET', '/users/3', 200, envelope(userJson(3, 'Mya Mya')))
      ..on('PATCH', '/users/3', 404, {'message': 'Not Found'});
    await openUser(tester, api, 'Mya Mya');
    api.on('GET', '/users/3', 404, {'message': 'Not Found'});

    await tester.tap(find.text('Make inactive'));
    await tester.pumpAndSettle();

    expect(
      find.text("This user no longer exists, or isn't yours to manage."),
      findsWidgets,
    );
    expect(find.text('Make active'), findsNothing);
  });
}
