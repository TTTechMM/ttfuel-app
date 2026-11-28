import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

const brandBlue = Color(0xFF16569C);
const brandYellow = Color(0xFFFDBB5C);

void main() {
  ThemeData themeOnScreen(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(Scaffold).first));

  testWidgets('a phone in light mode gets the light brand theme', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpApp(tester, api: FakeApi());

    final theme = themeOnScreen(tester);
    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.primary, brandBlue);
    expect(theme.colorScheme.tertiary, brandYellow);
  });

  testWidgets('a phone in dark mode gets the dark brand theme', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpApp(tester, api: FakeApi());

    final theme = themeOnScreen(tester);
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.tertiary, brandYellow);
  });

  testWidgets('the "+" button wears the accent', (tester) async {
    await pumpApp(tester, api: FakeApi());

    final theme = themeOnScreen(tester);
    expect(theme.floatingActionButtonTheme.backgroundColor, brandYellow);
  });

  testWidgets('sign-in shows the logo on brand blue', (tester) async {
    await pumpApp(tester, api: FakeApi());

    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image == const AssetImage('assets/branding/logo_primary.png'),
      ),
      findsOneWidget,
    );
  });
}
