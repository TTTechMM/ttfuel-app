import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  FakeApi signedInAs(String role) => FakeApi()
    ..on('POST', '/auth/refresh', 200, renewedTokenJson)
    ..on('GET', '/auth/me', 200, meJson(role: role));

  Future<void> openMore(WidgetTester tester) async {
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
  }

  testWidgets('an owner sees Company under More', (tester) async {
    await pumpApp(
      tester,
      api: signedInAs('owner'),
      tokens: InMemoryTokenStore(signedInTokens),
    );
    await openMore(tester);

    expect(find.text('Company'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Change password'), findsOneWidget);
  });

  testWidgets('a manager does not see Company under More', (tester) async {
    await pumpApp(
      tester,
      api: signedInAs('manager'),
      tokens: InMemoryTokenStore(signedInTokens),
    );
    await openMore(tester);

    expect(find.text('Company'), findsNothing);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Change password'), findsOneWidget);
  });

  Map<String, Object?> companyJson(String name) =>
      envelope({'id': 7, 'name': name, 'createdAt': null, 'updatedAt': null});

  Future<void> open(WidgetTester tester, FakeApi api, String item) async {
    await pumpApp(tester, api: api, tokens: InMemoryTokenStore(signedInTokens));
    await openMore(tester);
    await tester.tap(find.text(item));
    await tester.pumpAndSettle();
  }

  testWidgets('an owner views and renames the company', (tester) async {
    final api = signedInAs('owner')
      ..on('GET', '/company', 200, companyJson('TT Fuel Co'))
      ..on('PATCH', '/company', 200, companyJson('TT Fuel Group'));
    await open(tester, api, 'Company');

    expect(find.text('TT Fuel Co'), findsOneWidget);

    await tester.enterText(fieldLabelled('Company name'), 'TT Fuel Group');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('PATCH', '/company').single.data, {
      'name': 'TT Fuel Group',
    });
    expect(find.text('Saved.'), findsOneWidget);
  });

  testWidgets('a rejected company name shows under the field and keeps it', (
    tester,
  ) async {
    final api = signedInAs('owner')
      ..on('GET', '/company', 200, companyJson('TT Fuel Co'))
      ..on('PATCH', '/company', 400, {
        'message': 'Validation failed.',
        'errors': {
          'name': ['The name field is required.'],
        },
      });
    await open(tester, api, 'Company');

    await tester.enterText(fieldLabelled('Company name'), '');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(fieldLabelled('Company name'));
    expect(field.decoration?.errorText, 'The name field is required.');
    expect(find.text('Saved.'), findsNothing);
  });

  testWidgets('the company screen offers Retry when offline', (tester) async {
    final api = signedInAs('owner')..offline('GET', '/company');
    await open(tester, api, 'Company');

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
    api.on('GET', '/company', 200, companyJson('TT Fuel Co'));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('TT Fuel Co'), findsOneWidget);
  });

  Map<String, Object?> meWith({
    String name = 'Aung Aung',
    String? phone = '09123456789',
    String? address,
  }) {
    final me = meJson(role: 'manager', name: name);
    final data = {...me['data']! as Map<String, Object?>};
    data['phone'] = phone;
    data['address'] = address;
    return envelope(data);
  }

  testWidgets('a manager edits their own name, phone and address', (
    tester,
  ) async {
    final api = signedInAs('manager');
    api.on('GET', '/auth/me', 200, meWith(address: 'Yangon'));
    api.on(
      'PATCH',
      '/auth/me',
      200,
      meWith(name: 'Aung Ko', phone: '09987654321', address: 'Mandalay'),
    );
    await open(tester, api, 'Profile');

    expect(find.text('Aung Aung'), findsOneWidget);
    expect(find.text('09123456789'), findsOneWidget);
    expect(find.text('Yangon'), findsOneWidget);

    await tester.enterText(fieldLabelled('Name'), 'Aung Ko');
    await tester.enterText(fieldLabelled('Phone'), '09987654321');
    await tester.enterText(fieldLabelled('Address'), 'Mandalay');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.sent('PATCH', '/auth/me').single.data, {
      'name': 'Aung Ko',
      'phone': '09987654321',
      'address': 'Mandalay',
    });
    expect(find.text('Saved.'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Aung Ko'), findsOneWidget);
  });

  testWidgets('a rejected phone shows under the phone field', (tester) async {
    final api = signedInAs('owner')
      ..on('PATCH', '/auth/me', 400, {
        'message': 'Validation failed.',
        'errors': {
          'phone': ['The phone must start with 09.'],
        },
      });
    await open(tester, api, 'Profile');

    await tester.enterText(fieldLabelled('Phone'), '+959123');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(fieldLabelled('Phone'));
    expect(field.decoration?.errorText, 'The phone must start with 09.');
    expect(find.text('+959123'), findsOneWidget);
  });

  Map<String, Object?> meWithStations(String role, List<String>? names) {
    final me = meJson(role: role);
    final data = {...me['data']! as Map<String, Object?>};
    if (names != null) {
      data['stations'] = [
        for (final (i, name) in names.indexed) {'id': i + 1, 'name': name},
      ];
    }
    return envelope(data);
  }

  testWidgets('a manager sees the stations they run on Profile', (
    tester,
  ) async {
    final api = signedInAs('manager');
    api.on(
      'GET',
      '/auth/me',
      200,
      meWithStations('manager', ['Yangon North', 'Mandalay']),
    );
    await open(tester, api, 'Profile');

    expect(find.text('Your stations'), findsOneWidget);
    expect(find.text('Yangon North'), findsOneWidget);
    expect(find.text('Mandalay'), findsOneWidget);
    expect(find.text('No stations'), findsNothing);
  });

  testWidgets('a long station name fits under Your stations', (tester) async {
    usePhoneScreen(tester);
    const long = 'Shwe Pyi Thar Industrial Zone Number Three Fuel Station';
    final api = signedInAs('manager');
    api.on('GET', '/auth/me', 200, meWithStations('manager', [long]));
    await open(tester, api, 'Profile');
    await tester.scrollUntilVisible(
      find.text(long),
      300,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.text(long), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a manager whose stations come back empty reads No stations', (
    tester,
  ) async {
    final api = signedInAs('manager');
    api.on('GET', '/auth/me', 200, meWithStations('manager', []));
    await open(tester, api, 'Profile');

    expect(find.text('Your stations'), findsOneWidget);
    expect(find.text('No stations'), findsOneWidget);
  });

  testWidgets('an owner sees no stations section on Profile', (tester) async {
    await open(tester, signedInAs('owner'), 'Profile');

    expect(find.text('Your stations'), findsNothing);
    expect(find.text('No stations'), findsNothing);
  });

  Future<void> changePassword(
    WidgetTester tester, {
    String next = 'new-secret',
    String confirmation = 'new-secret',
  }) async {
    await tester.enterText(fieldLabelled('Current password'), 'old-secret');
    await tester.enterText(fieldLabelled('New password'), next);
    await tester.enterText(fieldLabelled('Confirm new password'), confirmation);
    await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
    await tester.pumpAndSettle();
  }

  testWidgets('changing the password keeps this phone signed in with the '
      'fresh tokens and says other devices are signed out', (tester) async {
    final tokens = InMemoryTokenStore(signedInTokens);
    final api = signedInAs('manager')
      ..on(
        'PATCH',
        '/auth/me/password',
        200,
        tokenPairJson(access: 'access-3', refresh: 'refresh-3'),
      );
    await pumpApp(tester, api: api, tokens: tokens);
    await openMore(tester);
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();

    await changePassword(tester);

    expect(api.sent('PATCH', '/auth/me/password').single.data, {
      'currentPassword': 'old-secret',
      'newPassword': 'new-secret',
    });
    expect(tokens.tokens?.access, 'access-3');
    expect(tokens.tokens?.refresh, 'refresh-3');
    expect(
      find.text('Password changed. Your other devices have been signed out.'),
      findsOneWidget,
    );
    expect(find.text('Sign out'), findsOneWidget);

    // The next request goes out with the fresh access token.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(
      api.sent('GET', '/auth/me').last.headers['Authorization'],
      'Bearer access-3',
    );
  });

  testWidgets('a new password must be 8 characters and confirmed before '
      'anything is sent', (tester) async {
    final api = signedInAs('manager');
    await pumpApp(tester, api: api, tokens: InMemoryTokenStore(signedInTokens));
    await openMore(tester);
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();

    await changePassword(tester, next: 'short', confirmation: 'shorter');

    expect(api.sent('PATCH', '/auth/me/password'), isEmpty);
    final next = tester.widget<TextField>(fieldLabelled('New password'));
    expect(next.decoration?.errorText, 'Use at least 8 characters.');
    final confirmation = tester.widget<TextField>(
      fieldLabelled('Confirm new password'),
    );
    expect(confirmation.decoration?.errorText, 'The passwords do not match.');
  });

  testWidgets('a wrong current password shows under that field', (
    tester,
  ) async {
    final tokens = InMemoryTokenStore(signedInTokens);
    final api = signedInAs('owner')
      ..on('PATCH', '/auth/me/password', 400, {
        'message': 'Validation failed.',
        'errors': {
          'currentPassword': ['The current password is incorrect.'],
        },
      });
    await pumpApp(tester, api: api, tokens: tokens);
    await openMore(tester);
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();

    await changePassword(tester);

    final field = tester.widget<TextField>(fieldLabelled('Current password'));
    expect(field.decoration?.errorText, 'The current password is incorrect.');
    expect(tokens.tokens?.access, 'access-2');
    expect(fieldLabelled('New password'), findsOneWidget);
  });
}
