import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'transactions_test.dart'
    show expenseJson, openTransactions, pageJson, sellJson, transactionsApi;

Map<String, Object?> buyJson(int id) => {
  ...sellJson(id),
  'transactionType': 'buy',
  'fuelPumpId': null,
  'userId': null,
  'startedAt': null,
  'endedAt': null,
  'totalLiter': '500.00',
  'fuelPump': null,
  'employee': null,
};

/// Opens transaction [json] from the list.
Future<FakeApi> openDetail(
  WidgetTester tester,
  Map<String, Object?> json,
  String listTitle,
) async {
  final id = json['id'];
  final api = transactionsApi()
    ..on('GET', '/transactions', 200, pageJson([json]))
    ..on('GET', '/transactions/$id', 200, envelope(json));
  await openTransactions(tester, api);
  await tester.tap(find.text(listTitle));
  await tester.pumpAndSettle();
  return api;
}

void main() {
  group('editing the note', () {
    testWidgets('sends only the note and shows the new one', (tester) async {
      final api = await openDetail(
        tester,
        sellJson(1),
        'Sell · Hlaing Station',
      );
      final edited = {...sellJson(1), 'note': 'Evening shift'};
      api
        ..on('PATCH', '/transactions/1', 200, envelope(edited))
        ..on('GET', '/transactions/1', 200, envelope(edited));

      await tester.tap(find.byTooltip('Edit note'));
      await tester.pumpAndSettle();
      await tester.enterText(fieldLabelled('Note'), 'Evening shift');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final sent = api.sent('PATCH', '/transactions/1');
      expect(sent, hasLength(1));
      expect(sent.single.data, {'note': 'Evening shift'});
      expect(find.text('Evening shift'), findsOneWidget);
      expect(find.text('Morning shift'), findsNothing);
      expect(find.text('Note saved.'), findsOneWidget);
    });

    testWidgets('a refusal shows the server message', (tester) async {
      final api = await openDetail(tester, sellJson(1), 'Sell · Hlaing Station')
        ..on('PATCH', '/transactions/1', 400, {
          'message': 'The transaction is already deleted.',
        });

      await tester.tap(find.byTooltip('Edit note'));
      await tester.pumpAndSettle();
      await tester.enterText(fieldLabelled('Note'), 'Evening shift');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(api.sent('PATCH', '/transactions/1'), hasLength(1));
      expect(find.text('The transaction is already deleted.'), findsOneWidget);
      expect(find.text('Morning shift'), findsOneWidget);
    });

    testWidgets('Cancel sends nothing', (tester) async {
      final api = await openDetail(
        tester,
        sellJson(1),
        'Sell · Hlaing Station',
      );

      await tester.tap(find.byTooltip('Edit note'));
      await tester.pumpAndSettle();
      await tester.enterText(fieldLabelled('Note'), 'Evening shift');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(api.sent('PATCH', '/transactions/1'), isEmpty);
    });
  });

  group('deleting', () {
    Future<void> askToDelete(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Delete transaction'));
      await tester.pumpAndSettle();
    }

    final dialog = find.byType(AlertDialog);
    Finder inDialog(String text) =>
        find.descendant(of: dialog, matching: find.text(text));

    testWidgets('a sell says its liters return to the tank', (tester) async {
      await openDetail(tester, sellJson(1), 'Sell · Hlaing Station');
      await askToDelete(tester);

      expect(inDialog('Delete this transaction?'), findsOneWidget);
      expect(
        inDialog("This will return 120.5 L to Tank A. This can't be undone."),
        findsOneWidget,
      );
    });

    testWidgets('a buy says its liters leave the tank', (tester) async {
      await openDetail(tester, buyJson(3), 'Buy · Hlaing Station');
      await askToDelete(tester);

      expect(
        inDialog("This will take 500 L out of Tank A. This can't be undone."),
        findsOneWidget,
      );
    });

    testWidgets('an expense says it has no stock effect', (tester) async {
      await openDetail(tester, expenseJson(2), 'Expense · Company-level');
      await askToDelete(tester);

      expect(
        inDialog("This has no effect on stock. This can't be undone."),
        findsOneWidget,
      );
    });

    testWidgets('Cancel sends nothing', (tester) async {
      final api = await openDetail(
        tester,
        sellJson(1),
        'Sell · Hlaing Station',
      );
      await askToDelete(tester);
      await tester.tap(inDialog('Cancel'));
      await tester.pumpAndSettle();

      expect(api.sent('DELETE', '/transactions/1'), isEmpty);
      expect(find.text('Ko Ko'), findsOneWidget);
    });

    testWidgets('confirming deletes it and goes back to a reloaded list', (
      tester,
    ) async {
      final api = await openDetail(tester, sellJson(1), 'Sell · Hlaing Station')
        ..on('DELETE', '/transactions/1', 200, envelope(null))
        ..on('GET', '/transactions', 200, pageJson([]));
      await askToDelete(tester);
      await tester.tap(inDialog('Delete'));
      await tester.pumpAndSettle();

      expect(api.sent('DELETE', '/transactions/1'), hasLength(1));
      expect(find.text('Transaction deleted.'), findsOneWidget);
      expect(find.text('No transactions in this period'), findsOneWidget);
    });

    testWidgets('a refusal shows the server message and keeps it', (
      tester,
    ) async {
      const reason = 'This buy can no longer be deleted: its fuel was sold.';
      final api = await openDetail(tester, buyJson(3), 'Buy · Hlaing Station')
        ..on('DELETE', '/transactions/3', 400, {'message': reason});
      await askToDelete(tester);
      await tester.tap(inDialog('Delete'));
      await tester.pumpAndSettle();

      expect(api.sent('DELETE', '/transactions/3'), hasLength(1));
      expect(find.text(reason), findsOneWidget);
      expect(find.text('Transaction'), findsOneWidget);
    });
  });

  testWidgets('a deleted transaction offers no edit or delete', (tester) async {
    await openDetail(
      tester,
      sellJson(1, deletedAt: '2026-11-21T09:00:00+06:30'),
      'Sell · Hlaing Station',
    );

    expect(find.text('Deleted on'), findsOneWidget);
    expect(find.byTooltip('Edit note'), findsNothing);
    expect(find.byTooltip('Delete transaction'), findsNothing);
  });

  group('Home, profit and the list reload after', () {
    Map<String, int> loadCounts(FakeApi api) => {
      for (final path in [
        '/transactions',
        '/transactions/summary',
        '/stations',
        '/profit/summary',
      ])
        path: api.sent('GET', path).length,
    };

    /// Home pauses while its tab is hidden, so check once it shows again.
    Future<void> expectEachReloaded(
      WidgetTester tester,
      Map<String, int> before,
      FakeApi api,
    ) async {
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      for (final MapEntry(key: path, value: count) in before.entries) {
        expect(api.sent('GET', path).length, greaterThan(count), reason: path);
      }
    }

    testWidgets('a note edit', (tester) async {
      final api = await openDetail(
        tester,
        sellJson(1),
        'Sell · Hlaing Station',
      );
      api.on('PATCH', '/transactions/1', 200, envelope(sellJson(1)));
      final before = loadCounts(api);

      await tester.tap(find.byTooltip('Edit note'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await expectEachReloaded(tester, before, api);
    });

    testWidgets('a delete', (tester) async {
      final api = await openDetail(
        tester,
        sellJson(1),
        'Sell · Hlaing Station',
      );
      api.on('DELETE', '/transactions/1', 200, envelope(null));
      final before = loadCounts(api);

      await tester.tap(find.byTooltip('Delete transaction'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Delete'),
        ),
      );
      await tester.pumpAndSettle();

      await expectEachReloaded(tester, before, api);
    });
  });
}
