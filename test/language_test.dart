import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/language.dart';

import 'support/harness.dart';

void main() {
  String? acceptLanguageOf(FakeApi api, String method, String path) =>
      api.sent(method, path).last.headers['Accept-Language'] as String?;

  testWidgets('a fresh install is in Burmese and asks the API for Burmese', (
    tester,
  ) async {
    final api = FakeApi()
      ..on('POST', '/auth/token', 401, {'message': 'မှန်ကန်မှုမရှိပါ။'});
    await pumpApp(tester, api: api, language: InMemoryLanguageStore());

    expect(fieldLabelled('အီးမေးလ် သို့မဟုတ် ဖုန်းနံပါတ်'), findsOneWidget);
    expect(fieldLabelled('စကားဝှက်'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'အကောင့်ဝင်ရန်'));
    await tester.pumpAndSettle();

    expect(acceptLanguageOf(api, 'POST', '/auth/token'), 'my');
  });

  testWidgets('switching to English in More changes the app and the API '
      'language, and is remembered', (tester) async {
    final api = FakeApi()
      ..on('POST', '/auth/refresh', 200, renewedTokenJson)
      ..on('GET', '/auth/me', 200, meJson());
    final language = InMemoryLanguageStore();
    await pumpApp(
      tester,
      api: api,
      tokens: InMemoryTokenStore(signedInTokens),
      language: language,
    );
    expect(acceptLanguageOf(api, 'POST', '/auth/refresh'), 'my');

    await tester.tap(find.text('နောက်ထပ်'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ဘာသာစကား'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Language'), findsWidgets);
    expect(language.language, AppLanguage.en);

    await leaveAndReturn(tester);
    expect(acceptLanguageOf(api, 'POST', '/auth/refresh'), 'en');

    await tester.pageBack();
    await tester.pumpAndSettle();
    for (final label in ['Home', 'Transactions', 'Stations', 'More']) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('Sign out'), findsOneWidget);

    // Closed and opened again: still English.
    await tester.pumpWidget(const SizedBox());
    await pumpApp(
      tester,
      api: api,
      tokens: InMemoryTokenStore(signedInTokens),
      language: language,
    );
    expect(find.text('Home'), findsWidgets);
  });

  testWidgets('English chosen earlier is used from the first request', (
    tester,
  ) async {
    final api = FakeApi()
      ..on('POST', '/auth/refresh', 200, renewedTokenJson)
      ..on('GET', '/auth/me', 200, meJson());
    await pumpApp(
      tester,
      api: api,
      tokens: InMemoryTokenStore(signedInTokens),
      language: InMemoryLanguageStore(AppLanguage.en),
    );

    expect(find.text('Home'), findsWidgets);
    expect(acceptLanguageOf(api, 'POST', '/auth/refresh'), 'en');
    expect(acceptLanguageOf(api, 'GET', '/auth/me'), 'en');
  });

  testWidgets('switching back to Burmese works the same way', (tester) async {
    final api = FakeApi()
      ..on('POST', '/auth/refresh', 200, renewedTokenJson)
      ..on('GET', '/auth/me', 200, meJson());
    final language = InMemoryLanguageStore(AppLanguage.en);
    await pumpApp(
      tester,
      api: api,
      tokens: InMemoryTokenStore(signedInTokens),
      language: language,
    );

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('မြန်မာ'));
    await tester.pumpAndSettle();

    expect(find.text('ဘာသာစကား'), findsWidgets);
    expect(language.language, AppLanguage.my);
  });
}
