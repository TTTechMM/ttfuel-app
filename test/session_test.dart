import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  testWidgets('a signed-in relaunch opens the shell without signing in', (
    tester,
  ) async {
    final api = FakeApi()
      ..on('POST', '/auth/refresh', 200, tokenPairJson())
      ..on('GET', '/auth/me', 200, meJson(role: 'manager', name: 'Su Su'));
    await pumpApp(tester, api: api, tokens: InMemoryTokenStore(signedInTokens));

    expect(fieldLabelled('Password'), findsNothing);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();

    expect(find.text('Su Su'), findsOneWidget);
    expect(find.text('Manager'), findsOneWidget);
  });

  testWidgets('signing out clears the tokens and returns to sign-in', (
    tester,
  ) async {
    final api = FakeApi()
      ..on('POST', '/auth/refresh', 200, tokenPairJson())
      ..on('GET', '/auth/me', 200, meJson());
    final tokens = InMemoryTokenStore(signedInTokens);
    await pumpApp(tester, api: api, tokens: tokens);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(tokens.tokens, isNull);
    expect(fieldLabelled('Password'), findsOneWidget);
    expect(find.textContaining('session has ended'), findsNothing);
  });

  testWidgets('a relaunch with no connection offers Retry', (tester) async {
    final api = FakeApi()..offline('POST', '/auth/refresh');
    final tokens = InMemoryTokenStore(signedInTokens);
    await pumpApp(tester, api: api, tokens: tokens);

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
    expect(tokens.tokens, isNotNull);
    // Shown at once: no automatic retries before the person taps Retry.
    expect(api.renewals, 1);

    api
      ..on('POST', '/auth/refresh', 200, tokenPairJson())
      ..on('GET', '/auth/me', 200, meJson());
    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsWidgets);
    expect(
      find.text('No connection. Check your internet and try again.'),
      findsNothing,
    );
  });
}
