import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'support/harness.dart';

void main() {
  testWidgets('a signed-out app opens on sign-in', (tester) async {
    await pumpApp(tester, api: FakeApi());

    expect(fieldLabelled('Email or phone'), findsOneWidget);
    expect(fieldLabelled('Password'), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);
  });

  testWidgets('signing in stores the tokens and shows the tab shell', (
    tester,
  ) async {
    final api = FakeApi()
      ..on('POST', '/auth/token', 200, tokenPairJson())
      ..on('GET', '/auth/me', 200, meJson());
    final tokens = InMemoryTokenStore();
    await pumpApp(tester, api: api, tokens: tokens);

    await tester.enterText(
      fieldLabelled('Email or phone'),
      ' owner@gmail.com ',
    );
    await tester.enterText(fieldLabelled('Password'), 'password');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(api.sent('POST', '/auth/token').single.data, {
      'login': ' owner@gmail.com ',
      'password': 'password',
    });
    expect(tokens.tokens?.access, 'access-1');
    expect(tokens.tokens?.refresh, 'refresh-1');
    for (final tab in ['Home', 'Transactions', 'Stations', 'More']) {
      expect(find.text(tab), findsWidgets);
    }
    expect(
      api.sent('GET', '/auth/me').single.headers['Authorization'],
      'Bearer access-1',
    );
  });

  Future<void> signIn(WidgetTester tester) async {
    await tester.enterText(fieldLabelled('Email or phone'), '09123456789');
    await tester.enterText(fieldLabelled('Password'), 'wrong');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
  }

  testWidgets('wrong credentials say so and stay on sign-in', (tester) async {
    final api = FakeApi()
      ..on('POST', '/auth/token', 401, {
        'message': 'These credentials do not match our records.',
      });
    final tokens = InMemoryTokenStore();
    await pumpApp(tester, api: api, tokens: tokens);

    await signIn(tester);

    expect(find.text('Wrong email/phone or password.'), findsOneWidget);
    expect(fieldLabelled('Password'), findsOneWidget);
    expect(tokens.tokens, isNull);
  });

  testWidgets('too many attempts asks the person to wait', (tester) async {
    final api = FakeApi()
      ..on('POST', '/auth/token', 429, {'message': 'Too many login attempts.'});
    await pumpApp(tester, api: api);

    await signIn(tester);

    expect(
      find.text('Too many attempts. Please wait a minute and try again.'),
      findsOneWidget,
    );
  });

  testWidgets('signing in offline says there is no connection', (tester) async {
    final api = FakeApi()..offline('POST', '/auth/token');
    await pumpApp(tester, api: api);

    await signIn(tester);

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'if loading the profile fails, sign-in leaves no session behind',
    (tester) async {
      final api = FakeApi()
        ..on('POST', '/auth/token', 200, tokenPairJson())
        ..offline('GET', '/auth/me');
      final tokens = InMemoryTokenStore();
      await pumpApp(tester, api: api, tokens: tokens);

      await signIn(tester);

      expect(tokens.tokens, isNull);
      expect(fieldLabelled('Password'), findsOneWidget);
      expect(
        find.text('No connection. Check your internet and try again.'),
        findsOneWidget,
      );
    },
  );
}
