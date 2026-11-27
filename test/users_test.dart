import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

Map<String, Object?> userJson(
  int id,
  String name, {
  String role = 'employee',
  String status = 'active',
  String? email,
  String? phone = '09111222333',
}) => {
  'id': id,
  'name': name,
  'email': email,
  'phone': phone,
  'role': role,
  'status': status,
  'address': null,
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
    ..on('GET', '/auth/me', 200, meJson(role: role));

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

  testWidgets('a manager adds an employee, with no role choice', (
    tester,
  ) async {
    final api = signedInAs('manager')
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
    });
    expect(find.text('User added.'), findsOneWidget);
    expect(find.text('Thida'), findsOneWidget);
  });

  testWidgets('an owner adds an employee without email or password', (
    tester,
  ) async {
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([]))
      ..on('POST', '/users', 201, envelope(userJson(9, 'Thida')));
    await openAddUser(tester, api);

    expect(find.text('Role'), findsOneWidget);
    expect(fieldLabelled('Email'), findsNothing);
    expect(fieldLabelled('Password'), findsNothing);

    await tester.enterText(fieldLabelled('Name'), 'Thida');
    await tester.enterText(fieldLabelled('Phone'), '09444555666');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('POST', '/users').single.data, {
      'name': 'Thida',
      'role': 'employee',
      'phone': '09444555666',
      'address': '',
    });
  });

  testWidgets('an owner adds a manager with email and password', (
    tester,
  ) async {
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

    await tester.enterText(fieldLabelled('Name'), 'Ko Ko');
    await tester.enterText(fieldLabelled('Email'), 'koko@gmail.com');
    await tester.enterText(fieldLabelled('Phone'), '09777888999');
    await tester.enterText(fieldLabelled('Address'), 'Mandalay');
    await tester.enterText(fieldLabelled('Password'), 'secret123');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('POST', '/users').single.data, {
      'name': 'Ko Ko',
      'role': 'manager',
      'email': 'koko@gmail.com',
      'phone': '09777888999',
      'address': 'Mandalay',
      'password': 'secret123',
    });
    expect(find.text('User added.'), findsOneWidget);
  });

  testWidgets('server field errors show under their fields', (tester) async {
    final api = signedInAs('owner')
      ..on('GET', '/users', 200, usersPage([]))
      ..on('POST', '/users', 400, {
        'message': 'Validation failed.',
        'errors': {
          'phone': ['The phone must start with 09.'],
          'password': ['The password field is required.'],
        },
      });
    await openAddUser(tester, api);

    await tester.tap(find.text('Manager'));
    await tester.pumpAndSettle();
    await tester.enterText(fieldLabelled('Name'), 'Ko Ko');
    await tester.enterText(fieldLabelled('Phone'), '+959777888999');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final phone = tester.widget<TextField>(fieldLabelled('Phone'));
    expect(phone.decoration?.errorText, 'The phone must start with 09.');
    final password = tester.widget<TextField>(fieldLabelled('Password'));
    expect(password.decoration?.errorText, 'The password field is required.');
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
}
