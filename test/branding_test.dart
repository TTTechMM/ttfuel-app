import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ttfuel_app/theme.dart' show TransactionTypeColors;
import 'package:ttfuel_app/transaction_type.dart';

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

  testWidgets('each transaction type has its colour in light mode', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpApp(tester, api: FakeApi());

    final colors = themeOnScreen(tester).extension<TransactionTypeColors>()!;
    expect(colors.of(TransactionType.sell), (
      foreground: const Color(0xFF2E7D32),
      background: const Color(0xFFE3F1E4),
    ));
    expect(colors.of(TransactionType.buy), (
      foreground: const Color(0xFFE65100),
      background: const Color(0xFFFDE9D9),
    ));
    expect(colors.of(TransactionType.expense), (
      foreground: const Color(0xFF0288D1),
      background: const Color(0xFFE1F2FB),
    ));
  });

  testWidgets('each transaction type has its colour in dark mode', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpApp(tester, api: FakeApi());

    final colors = themeOnScreen(tester).extension<TransactionTypeColors>()!;
    expect(colors.of(TransactionType.sell), (
      foreground: const Color(0xFF81C784),
      background: const Color(0xFF1E3A20),
    ));
    expect(colors.of(TransactionType.buy), (
      foreground: const Color(0xFFFFB74D),
      background: const Color(0xFF4A2C10),
    ));
    expect(colors.of(TransactionType.expense), (
      foreground: const Color(0xFF4FC3F7),
      background: const Color(0xFF0F3446),
    ));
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
