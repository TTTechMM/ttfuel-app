import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

/// As the API writes it in the email: with a trailing slash.
const _resetLink = '/ttfuel/reset-password/?token=abc123';

const _invalidLink = {
  'message': 'Validation failed',
  'errors': {
    'token': ['This password reset link is invalid or has expired.'],
  },
};

final _sentReply = envelope(null);

void main() {
  group('forgot password', () {
    Future<void> openForgotPassword(WidgetTester tester, FakeApi api) async {
      await pumpApp(tester, api: api);
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
    }

    testWidgets('sign-in tells managers to ask their owner', (tester) async {
      await pumpApp(tester, api: FakeApi());

      expect(find.text('Forgot password?'), findsOneWidget);
      expect(
        find.text('Managers: ask your owner to set a new password.'),
        findsOneWidget,
      );
    });

    testWidgets('sends the email and always shows the same confirmation', (
      tester,
    ) async {
      final api = FakeApi()
        ..on('POST', '/auth/password-reset', 200, _sentReply);
      await openForgotPassword(tester, api);

      await tester.enterText(fieldLabelled('Email'), ' owner@gmail.com ');
      await tester.tap(find.widgetWithText(FilledButton, 'Send link'));
      await tester.pumpAndSettle();

      expect(api.sent('POST', '/auth/password-reset').single.data, {
        'email': 'owner@gmail.com',
      });
      expect(
        find.text(
          "If that email belongs to an owner, we've sent a link. "
          'It works once, for 60 minutes.',
        ),
        findsOneWidget,
      );
      expect(fieldLabelled('Email'), findsNothing);

      await tester.tap(find.text('Back to sign in'));
      await tester.pumpAndSettle();
      expect(fieldLabelled('Email or phone'), findsOneWidget);
    });

    testWidgets('shows the API error under the email', (tester) async {
      final api = FakeApi()
        ..on('POST', '/auth/password-reset', 400, {
          'message': 'Validation failed',
          'errors': {
            'email': ['The email field must be a valid email address.'],
          },
        });
      await openForgotPassword(tester, api);

      await tester.enterText(fieldLabelled('Email'), 'not-an-email');
      await tester.tap(find.widgetWithText(FilledButton, 'Send link'));
      await tester.pumpAndSettle();

      expect(
        find.text('The email field must be a valid email address.'),
        findsOneWidget,
      );
    });

    testWidgets('too many requests asks the person to wait', (tester) async {
      final api = FakeApi()
        ..on('POST', '/auth/password-reset', 429, {'message': 'Too many.'});
      await openForgotPassword(tester, api);

      await tester.enterText(fieldLabelled('Email'), 'owner@gmail.com');
      await tester.tap(find.widgetWithText(FilledButton, 'Send link'));
      await tester.pumpAndSettle();

      expect(
        find.text('Too many attempts. Please wait a minute and try again.'),
        findsOneWidget,
      );
    });
  });

  group('the Password Reset Link', () {
    Future<void> fillNewPassword(
      WidgetTester tester, {
      String password = 'new-password',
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

    testWidgets('opens the new-password screen and sets the password', (
      tester,
    ) async {
      final api = FakeApi()
        ..on('POST', '/auth/password-reset/confirm', 200, _sentReply);
      await pumpApp(tester, api: api);
      await openLink(tester, _resetLink);

      expect(find.text('Create new password'), findsOneWidget);
      await fillNewPassword(tester);

      expect(api.sent('POST', '/auth/password-reset/confirm').single.data, {
        'token': 'abc123',
        'password': 'new-password',
      });
      expect(
        find.text('Password reset. Sign in with your new password.'),
        findsOneWidget,
      );
      expect(fieldLabelled('Email or phone'), findsOneWidget);
    });

    testWidgets('opens straight to the screen when the link starts the app', (
      tester,
    ) async {
      tester.binding.platformDispatcher.defaultRouteNameTestValue = _resetLink;
      addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
      );

      await pumpApp(tester, api: FakeApi());

      expect(find.text('Create new password'), findsOneWidget);
    });

    testWidgets('still opens for someone signed in, and signs them out after', (
      tester,
    ) async {
      final api = FakeApi()
        ..on('POST', '/auth/refresh', 200, renewedTokenJson)
        ..on('GET', '/auth/me', 200, meJson())
        ..on('POST', '/auth/password-reset/confirm', 200, _sentReply);
      final tokens = InMemoryTokenStore(signedInTokens);
      await pumpApp(tester, api: api, tokens: tokens);
      await openLink(tester, _resetLink);

      expect(find.text('Create new password'), findsOneWidget);
      await fillNewPassword(tester);

      expect(
        api
            .sent('POST', '/auth/password-reset/confirm')
            .single
            .headers['Authorization'],
        isNull,
      );
      expect(tokens.tokens, isNull);
      expect(fieldLabelled('Email or phone'), findsOneWidget);
    });

    testWidgets('checks the password rules before sending', (tester) async {
      final api = FakeApi();
      await pumpApp(tester, api: api);
      await openLink(tester, _resetLink);

      await fillNewPassword(tester, password: 'short');
      expect(find.text('Use at least 8 characters.'), findsOneWidget);

      await fillNewPassword(
        tester,
        password: 'new-password',
        confirmation: 'other-password',
      );
      expect(find.text('The passwords do not match.'), findsOneWidget);
      expect(api.sent('POST', '/auth/password-reset/confirm'), isEmpty);
    });

    testWidgets('an expired or used link says so and offers a new one', (
      tester,
    ) async {
      final api = FakeApi()
        ..on('POST', '/auth/password-reset/confirm', 400, _invalidLink);
      await pumpApp(tester, api: api);
      await openLink(tester, _resetLink);

      await fillNewPassword(tester);

      expect(
        find.text(
          'This link has expired or was already used. Ask for a new one.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Ask for a new link'));
      await tester.pumpAndSettle();
      expect(fieldLabelled('Email'), findsOneWidget);
    });

    testWidgets('a link without a token says so straight away', (tester) async {
      await pumpApp(tester, api: FakeApi());
      await openLink(tester, '/ttfuel/reset-password');

      expect(
        find.text(
          'This link has expired or was already used. Ask for a new one.',
        ),
        findsOneWidget,
      );
      expect(fieldLabelled('New password'), findsNothing);
    });

    for (final (name, link) in [
      ('the form', _resetLink),
      ('a link without a token', '/ttfuel/reset-password'),
    ]) {
      testWidgets('cancel on $name goes to sign-in', (tester) async {
        final api = FakeApi();
        await pumpApp(tester, api: api);
        await openLink(tester, link);

        await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
        await tester.pumpAndSettle();

        expect(fieldLabelled('Email or phone'), findsOneWidget);
        expect(api.sent('POST', '/auth/password-reset/confirm'), isEmpty);
      });
    }

    testWidgets('cancel keeps someone signed in, and goes home', (
      tester,
    ) async {
      final api = FakeApi()
        ..on('POST', '/auth/refresh', 200, renewedTokenJson)
        ..on('GET', '/auth/me', 200, meJson());
      final tokens = InMemoryTokenStore(signedInTokens);
      await pumpApp(tester, api: api, tokens: tokens);
      await openLink(tester, _resetLink);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Create new password'), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(tokens.tokens, isNotNull);
    });

    testWidgets('shows the API password error under the field', (tester) async {
      final api = FakeApi()
        ..on('POST', '/auth/password-reset/confirm', 400, {
          'message': 'Validation failed',
          'errors': {
            'password': ['The password field must be at least 8 characters.'],
          },
        });
      await pumpApp(tester, api: api);
      await openLink(tester, _resetLink);

      await fillNewPassword(tester);

      expect(
        find.text('The password field must be at least 8 characters.'),
        findsOneWidget,
      );
      expect(fieldLabelled('New password'), findsOneWidget);
    });
  });
}
