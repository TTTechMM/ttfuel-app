import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'record_buy_test.dart' show choose, save;
import 'support/harness.dart';
import 'transactions_test.dart'
    show expenseJson, openTransactions, pageJson, sellJson, transactionsApi;

const companyWide = 'Company-wide (no station)';

/// [transactionsApi] for an owner, or a manager with [role], that takes a
/// new expense.
FakeApi expenseApi({String role = 'owner'}) => transactionsApi()
  ..on('GET', '/auth/me', 200, meJson(role: role))
  ..on('POST', '/transactions', 201, envelope(expenseJson(9)));

Future<void> openExpenseForm(WidgetTester tester, FakeApi api) async {
  await openTransactions(tester, api);
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Expense'));
  await tester.pumpAndSettle();
}

InputDecorator decoratorOf(WidgetTester tester, String label) => tester.widget(
  find
      .ancestor(of: find.text(label), matching: find.byType(InputDecorator))
      .first,
);

void main() {
  testWidgets(
    "an owner's expense starts Company-level and sends no station, then the "
    'list and Home reload',
    (tester) async {
      final api = expenseApi();
      await openExpenseForm(tester, api);

      expect(find.text('New Expense'), findsOneWidget);
      expect(find.text(companyWide), findsOneWidget);
      expect(find.text('22 Nov 2026, 10:00 AM'), findsOneWidget);
      expect(find.text('Fuel tank'), findsNothing);
      expect(find.text('Liter price'), findsNothing);

      await tester.enterText(fieldLabelled('Total amount'), '50000');
      await tester.enterText(fieldLabelled('Note'), 'Office rent');
      final summaryLoads = api.sent('GET', '/transactions/summary').length;
      final profitLoads = api.sent('GET', '/profit/summary').length;
      api.on(
        'GET',
        '/transactions',
        200,
        pageJson([expenseJson(9), sellJson(1)]),
      );
      await save(tester);

      expect(api.sent('POST', '/transactions').single.data, {
        'transactionType': 'expense',
        'transactedAt': '2026-11-22T10:00:00+06:30',
        'totalAmount': '50000',
        'note': 'Office rent',
      });
      expect(find.text('Transaction recorded.'), findsOneWidget);
      expect(find.text('New Expense'), findsNothing);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(
        api.sent('GET', '/transactions/summary').length,
        greaterThan(summaryLoads),
      );
      expect(
        api.sent('GET', '/profit/summary').length,
        greaterThan(profitLoads),
      );
    },
  );

  testWidgets("an owner's station expense sends the station", (tester) async {
    final api = expenseApi();
    await openExpenseForm(tester, api);

    await choose(tester, companyWide, 'Mayangone Station');
    await tester.enterText(fieldLabelled('Total amount'), '12000.50');
    await save(tester);

    expect(api.sent('POST', '/transactions').single.data, {
      'transactionType': 'expense',
      'stationId': 2,
      'transactedAt': '2026-11-22T10:00:00+06:30',
      'totalAmount': '12000.50',
      'note': null,
    });
  });

  testWidgets(
    "a manager's expense has no Company-wide option and needs a station",
    (tester) async {
      final api = expenseApi(role: 'manager');
      await openExpenseForm(tester, api);

      expect(find.text(companyWide), findsNothing);
      await tester.enterText(fieldLabelled('Total amount'), '50000');
      await save(tester);

      expect(api.sent('POST', '/transactions'), isEmpty);
      expect(decoratorOf(tester, 'Station').decoration.errorText, 'Required');

      await tester.tap(find.text('Station'));
      await tester.pumpAndSettle();
      expect(find.text(companyWide), findsNothing);
      await tester.tap(find.text('Hlaing Station').last);
      await tester.pumpAndSettle();
      await save(tester);

      expect(api.sent('POST', '/transactions').single.data, {
        'transactionType': 'expense',
        'stationId': 1,
        'transactedAt': '2026-11-22T10:00:00+06:30',
        'totalAmount': '50000',
        'note': null,
      });
    },
  );

  testWidgets('server field errors show under their fields, input kept', (
    tester,
  ) async {
    const stationRequired = 'The station field is required.';
    const amountTooLow = 'The total amount must be at least 0.01.';
    final api = expenseApi(role: 'manager');
    await openExpenseForm(tester, api);
    await choose(tester, 'Station', 'Hlaing Station');
    await tester.enterText(fieldLabelled('Total amount'), '50000');
    api.on('POST', '/transactions', 400, {
      'message': 'Validation failed',
      'errors': {
        'stationId': [stationRequired],
        'totalAmount': [amountTooLow],
      },
    });
    await save(tester);

    expect(
      decoratorOf(tester, 'Hlaing Station').decoration.errorText,
      stationRequired,
    );
    expect(
      decoratorOf(tester, 'Total amount').decoration.errorText,
      amountTooLow,
    );
    expect(find.text('New Expense'), findsOneWidget);
    expect(
      tester.widget<TextField>(fieldLabelled('Total amount')).controller!.text,
      '50000',
    );
  });

  testWidgets('a missing amount is flagged without sending anything', (
    tester,
  ) async {
    final api = expenseApi();
    await openExpenseForm(tester, api);
    await save(tester);

    expect(api.sent('POST', '/transactions'), isEmpty);
    expect(find.text('Required'), findsOneWidget);
  });

  testWidgets('a time later today is refused before sending', (tester) async {
    final api = expenseApi();
    await openExpenseForm(tester, api);
    await tester.enterText(fieldLabelled('Total amount'), '50000');

    await tester.tap(find.text('22 Nov 2026, 10:00 AM'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final inPicker = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(inPicker.at(0), '11');
    await tester.enterText(inPicker.at(1), '30');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await save(tester);
    expect(api.sent('POST', '/transactions'), isEmpty);
    expect(find.text("Can't be in the future"), findsOneWidget);
  });
}
