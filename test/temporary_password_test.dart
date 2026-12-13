import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/language.dart';

import 'support/harness.dart';
import 'support/home.dart';

const _ownPassword = '/auth/me/own-password';

/// An owner whose password an admin set must create their own before anything
/// else in the app.
void main() {
  FakeApi temporaryPasswordApi() => homeApi()
    ..on('POST', '/auth/token', 200, tokenPairJson())
    ..on('POST', '/auth/refresh', 200, renewedTokenJson)
    ..on('GET', '/auth/me', 200, meJson(hasTemporaryPassword: true));

  final createTitle = find.widgetWithText(AppBar, 'Create new password');

  Future<void> signIn(WidgetTester tester) async {
    await tester.enterText(fieldLabelled('Email or phone'), '09123456789');
    await tester.enterText(fieldLabelled('Password'), 'from-the-admin');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
  }

  Future<void> save(
    WidgetTester tester, {
    String password = 'my-own-password',
    String? confirmation,
  }) async {
    await tester.enterText(fieldLabelled('New password'), password);
    await tester.enterText(
      fieldLabelled('Confirm new password'),
      confirmation ?? password,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save new password'));
    await tester.pumpAndSettle();
  }

  testWidgets('signing in with one leads to creating a password, then Home', (
    tester,
  ) async {
    final api = temporaryPasswordApi()
      ..on(
        'POST',
        _ownPassword,
        200,
        tokenPairJson(access: 'access-own', refresh: 'refresh-own'),
      );
    final tokens = InMemoryTokenStore();
    await pumpApp(tester, api: api, tokens: tokens);

    await signIn(tester);
    expect(createTitle, findsOneWidget);
    expect(fieldLabelled('Current password'), findsNothing);
    expect(find.byType(BackButton), findsNothing);

    await save(tester);

    expect(api.sent('POST', _ownPassword).single.data, {
      'newPassword': 'my-own-password',
    });
    expect(find.widgetWithText(AppBar, 'Home'), findsOneWidget);
    expect(tokens.tokens?.access, 'access-own');
    expect(tokens.tokens?.refresh, 'refresh-own');
    expect(api.sent('POST', '/auth/token'), hasLength(1));
  });

  group('someone who signed in earlier', () {
    Future<InMemoryTokenStore> reopen(WidgetTester tester, FakeApi api) async {
      final tokens = InMemoryTokenStore(signedInTokens);
      await pumpApp(tester, api: api, tokens: tokens);
      return tokens;
    }

    testWidgets('comes back to the screen, and no link gets past it', (
      tester,
    ) async {
      await reopen(tester, temporaryPasswordApi());
      expect(createTitle, findsOneWidget);

      for (final location in ['/home', '/stations', '/more/password']) {
        await openLink(tester, location);
        expect(createTitle, findsOneWidget, reason: location);
      }
    });

    testWidgets('can use a Password Reset Link instead', (tester) async {
      await reopen(tester, temporaryPasswordApi());

      await openLink(tester, '/ttfuel/reset-password/?token=abc123');

      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('can sign out', (tester) async {
      final tokens = await reopen(tester, temporaryPasswordApi());

      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();

      expect(fieldLabelled('Email or phone'), findsOneWidget);
      expect(tokens.tokens, isNull);
    });

    testWidgets('reads the screen in Burmese', (tester) async {
      usePhoneScreen(tester);
      await pumpApp(
        tester,
        api: temporaryPasswordApi(),
        tokens: InMemoryTokenStore(signedInTokens),
        language: InMemoryLanguageStore(AppLanguage.my),
      );

      expect(find.text('စကားဝှက် အသစ် ဖန်တီးရန်'), findsOneWidget);
      expect(find.text('အကောင့်မှ ထွက်ရန်'), findsOneWidget);
    });

    testWidgets('is told of a short, empty or mismatched password', (
      tester,
    ) async {
      final api = temporaryPasswordApi();
      await reopen(tester, api);

      for (final short in ['', '1234567']) {
        await save(tester, password: short);
        expect(find.text('Use at least 8 characters.'), findsOneWidget);
      }
      await save(tester, confirmation: 'something-else');
      expect(find.text('The passwords do not match.'), findsOneWidget);
      expect(find.text('my-own-password'), findsOneWidget);
      expect(find.text('something-else'), findsOneWidget);
      expect(api.sent('POST', _ownPassword), isEmpty);
    });

    testWidgets('is told when it is the Temporary Password again', (
      tester,
    ) async {
      const reused =
          'The new password must be different from the temporary password.';
      final api = temporaryPasswordApi()
        ..on('POST', _ownPassword, 400, {
          'message': 'Validation failed',
          'errors': {
            'newPassword': [reused],
          },
        });
      await reopen(tester, api);

      await save(tester);

      expect(find.text(reused), findsOneWidget);
      expect(find.text('my-own-password'), findsNWidgets(2));
      expect(createTitle, findsOneWidget);
    });

    testWidgets('keeps what they typed when offline', (tester) async {
      await reopen(
        tester,
        temporaryPasswordApi()..offline('POST', _ownPassword),
      );

      await save(tester);

      expect(
        find.text('No connection. Check your internet and try again.'),
        findsOneWidget,
      );
      expect(find.text('my-own-password'), findsNWidgets(2));
    });

    testWidgets('goes back to sign-in when an admin has set another one', (
      tester,
    ) async {
      final api = temporaryPasswordApi();
      await reopen(tester, api);
      api
        ..on('POST', _ownPassword, 401, unauthenticated)
        ..on('POST', '/auth/refresh', 401, unauthenticated);

      await save(tester);

      expect(fieldLabelled('Email or phone'), findsOneWidget);
    });
  });

  for (final role in ['owner', 'manager']) {
    testWidgets('a $role with an ordinary password never gets the screen', (
      tester,
    ) async {
      final api = homeApi()
        ..on('POST', '/auth/refresh', 200, renewedTokenJson)
        ..on('GET', '/auth/me', 200, meJson(role: role));
      await pumpApp(
        tester,
        api: api,
        tokens: InMemoryTokenStore(signedInTokens),
      );
      expect(find.widgetWithText(AppBar, 'Home'), findsOneWidget);

      await openLink(tester, '/create-password');

      expect(createTitle, findsNothing);
      expect(find.widgetWithText(AppBar, 'Home'), findsOneWidget);
    });
  }
}
