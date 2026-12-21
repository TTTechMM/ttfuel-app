import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/theme.dart';
import 'package:ttfuel_app/transaction_type.dart';

import 'support/harness.dart';
import 'support/transactions.dart';

/// The queries `GET /transactions` was sent with, in order.
List<Map<String, String>> listQueries(FakeApi api) => [
  for (final r in api.sent('GET', '/transactions')) r.uri.queryParameters,
];

const defaultQuery = {
  'page': '1',
  'size': '20',
  'startDate': '2026-11-01',
  'endDate': '2026-11-22',
  'trashed': 'without',
};

void main() {
  testWidgets('lists this month so far, newest first, 20 at a time', (
    tester,
  ) async {
    final api = transactionsApi();
    await openTransactions(tester, api);

    expect(listQueries(api), [defaultQuery]);
    expect(find.text('Sell · Hlaing Station'), findsOneWidget);
    expect(find.text('Octane 92 · 20 Nov 2026'), findsOneWidget);
    expect(find.text('421,750 Ks'), findsOneWidget);
    expect(find.text('120.5 L'), findsOneWidget);
    expect(find.text('Expense · Company-level'), findsOneWidget);
    expect(find.text('Expense · 18 Nov 2026'), findsOneWidget);
    expect(find.text('50,000 Ks'), findsOneWidget);
  });

  testWidgets('scrolling to the end loads the next page until there is none', (
    tester,
  ) async {
    final api = transactionsApi()
      ..once(
        'GET',
        '/transactions',
        200,
        pageJson([
          for (var i = 1; i <= 20; i++) sellJson(i, station: 'Station $i'),
        ], nextPage: 2),
      )
      ..on(
        'GET',
        '/transactions',
        200,
        pageJson([sellJson(21, station: 'Station 21')], page: 2),
      );
    await openTransactions(tester, api);

    expect(listQueries(api), [defaultQuery]);
    expect(find.text('Sell · Station 21'), findsNothing);

    await tester.scrollUntilVisible(find.text('Sell · Station 21'), 300);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();

    expect(listQueries(api), [
      defaultQuery,
      {...defaultQuery, 'page': '2'},
    ]);
    expect(find.text('Sell · Station 21'), findsOneWidget);
  });

  testWidgets('each row wears its transaction type colour', (tester) async {
    await openTransactions(tester, transactionsApi());

    expectRowWearsType(tester, 'Sell · Hlaing Station', TransactionType.sell);
    expectRowWearsType(
      tester,
      'Expense · Company-level',
      TransactionType.expense,
    );
  });

  testWidgets('a long station name fits beside the type avatar', (
    tester,
  ) async {
    usePhoneScreen(tester);
    const long = 'Shwe Pyi Thar Industrial Zone Number Three Fuel Station';
    final api = transactionsApi()
      ..on('GET', '/transactions', 200, pageJson([sellJson(1, station: long)]));
    await openTransactions(tester, api);

    expect(find.text('Sell · $long'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a deleted transaction is greyed out and marked Deleted', (
    tester,
  ) async {
    final api = transactionsApi()
      ..on(
        'GET',
        '/transactions',
        200,
        pageJson([
          sellJson(1, station: 'Live Station'),
          sellJson(
            2,
            station: 'Gone Station',
            deletedAt: '2026-11-21T09:00:00+06:30',
          ),
        ]),
      );
    await openTransactions(tester, api);

    Color? colorOf(String text) =>
        tester.renderObject<RenderParagraph>(find.text(text)).text.style?.color;
    final disabled = Theme.of(tester.element(find.text('Sell · Gone Station')))
        .disabledColor;

    expect(find.text('Octane 92 · 20 Nov 2026 · Deleted'), findsOneWidget);
    expect(colorOf('Sell · Gone Station'), disabled);
    expect(colorOf('Octane 92 · 20 Nov 2026 · Deleted'), disabled);
    expect(
      tester
          .renderObjectList<RenderParagraph>(find.text('421,750 Ks'))
          .map((p) => p.text.style?.color),
      [isNot(disabled), disabled],
    );
    expect(colorOf('Sell · Live Station'), isNot(disabled));

    final goneAvatar = avatarInRow(tester, 'Sell · Gone Station');
    final goneIcon = goneAvatar.child! as Icon;
    expect(goneIcon.icon, Icons.delete_outline);
    expect(goneIcon.color, disabled);
    expect(
      goneAvatar.backgroundColor,
      isNot(TransactionTypeColors.light.sell.background),
    );
  });

  testWidgets('tapping a sell shows everything about it', (tester) async {
    final api = transactionsApi()
      ..on('GET', '/transactions/1', 200, envelope(sellJson(1)));
    await openTransactions(tester, api);
    await tester.tap(find.text('Sell · Hlaing Station'));
    await tester.pumpAndSettle();

    expect(api.sent('GET', '/transactions/1'), hasLength(1));
    for (final (label, value) in [
      ('Type', 'Sell'),
      ('Station', 'Hlaing Station'),
      ('Fuel tank', 'Tank A · Octane 92'),
      ('Fuel pump', 'Pump 1'),
      ('Employee', 'Ko Ko'),
      ('Started', '20 Nov 2026, 8:00 AM'),
      ('Ended', '20 Nov 2026, 3:00 PM'),
      ('Liter price', '3,500 Ks'),
      ('Liters', '120.5 L'),
      ('Amount', '421,750 Ks'),
      ('Note', 'Morning shift'),
      ('Recorded', '20 Nov 2026, 3:05 PM'),
    ]) {
      final row = find.ancestor(
        of: find.text(label),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(of: row, matching: find.text(value)),
        findsOneWidget,
        reason: label,
      );
    }
    expect(find.text('Date'), findsNothing);
    expect(find.text('Deleted on'), findsNothing);
  });

  testWidgets('a sell credited to no one shows its employee as a dash', (
    tester,
  ) async {
    final unattributed = {...sellJson(1), 'userId': null, 'employee': null};
    final api = transactionsApi()
      ..on('GET', '/transactions/1', 200, envelope(unattributed));
    await openTransactions(tester, api);
    await tester.tap(find.text('Sell · Hlaing Station'));
    await tester.pumpAndSettle();

    final row = find.ancestor(
      of: find.text('Employee'),
      matching: find.byType(ListTile),
    );
    expect(find.descendant(of: row, matching: find.text('-')), findsOneWidget);
  });

  testWidgets('a buy has no employee row', (tester) async {
    final buy = {
      ...sellJson(1),
      'transactionType': 'buy',
      'fuelPumpId': null,
      'fuelPump': null,
      'userId': null,
      'employee': null,
      'startedAt': null,
      'endedAt': null,
    };
    final api = transactionsApi()
      ..on('GET', '/transactions', 200, pageJson([buy]))
      ..on('GET', '/transactions/1', 200, envelope(buy));
    await openTransactions(tester, api);
    await tester.tap(find.text('Buy · Hlaing Station'));
    await tester.pumpAndSettle();

    expect(find.text('Fuel tank'), findsOneWidget);
    expect(find.text('Employee'), findsNothing);
  });

  testWidgets("a buy shows its transport charge per liter", (tester) async {
    final buy = {
      ...sellJson(1),
      'transactionType': 'buy',
      'fuelPumpId': null,
      'fuelPump': null,
      'userId': null,
      'employee': null,
      'startedAt': null,
      'endedAt': null,
      'transportCharge': '50.00',
    };
    final api = transactionsApi()
      ..on('GET', '/transactions', 200, pageJson([buy]))
      ..on('GET', '/transactions/1', 200, envelope(buy));
    await openTransactions(tester, api);
    await tester.tap(find.text('Buy · Hlaing Station'));
    await tester.pumpAndSettle();

    final row = find.ancestor(
      of: find.text('Transport charge per liter'),
      matching: find.byType(ListTile),
    );
    expect(
      find.descendant(of: row, matching: find.text('50 Ks')),
      findsOneWidget,
    );
  });

  testWidgets('an expense leaves out what it has no part in', (tester) async {
    final api = transactionsApi()
      ..on('GET', '/transactions/2', 200, envelope(expenseJson(2)));
    await openTransactions(tester, api);
    await tester.tap(find.text('Expense · Company-level'));
    await tester.pumpAndSettle();

    expect(find.text('18 Nov 2026, 10:00 AM'), findsOneWidget);
    expect(find.text('Company-level'), findsOneWidget);
    expect(find.text('50,000 Ks'), findsOneWidget);
    for (final absent in [
      'Fuel tank',
      'Fuel pump',
      'Employee',
      'Started',
      'Liter price',
      'Transport charge per liter',
      'Liters',
      'Note',
    ]) {
      expect(find.text(absent), findsNothing, reason: absent);
    }
  });

  testWidgets('a deleted transaction says when it was deleted', (tester) async {
    final deleted = sellJson(1, deletedAt: '2026-11-21T09:00:00+06:30');
    final api = transactionsApi()
      ..on('GET', '/transactions', 200, pageJson([deleted]))
      ..on('GET', '/transactions/1', 200, envelope(deleted));
    await openTransactions(tester, api);
    await tester.tap(find.text('Sell · Hlaing Station'));
    await tester.pumpAndSettle();

    expect(find.text('Deleted on'), findsOneWidget);
    expect(find.text('21 Nov 2026, 9:00 AM'), findsOneWidget);
  });

  testWidgets('an offline detail says so, and Retry loads it', (tester) async {
    final api = transactionsApi()..offline('GET', '/transactions/1');
    await openTransactions(tester, api);
    await tester.tap(find.text('Sell · Hlaing Station'));
    await tester.pumpAndSettle();

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
    api.on('GET', '/transactions/1', 200, envelope(sellJson(1)));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Ko Ko'), findsOneWidget);
  });

  testWidgets('an empty period says there is nothing in it', (tester) async {
    final api = transactionsApi()
      ..on('GET', '/transactions', 200, pageJson([]));
    await openTransactions(tester, api);

    expect(find.text('No transactions in this period'), findsOneWidget);
  });

  testWidgets('an offline list says so, and Retry loads it', (tester) async {
    final api = transactionsApi()..offline('GET', '/transactions');
    await openTransactions(tester, api);

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
    api.on('GET', '/transactions', 200, pageJson([sellJson(1)]));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Sell · Hlaing Station'), findsOneWidget);
  });

  testWidgets('pulling down reloads from the first page', (tester) async {
    final api = transactionsApi()
      ..once('GET', '/transactions', 200, pageJson([sellJson(1)]));
    await openTransactions(tester, api);
    api.on(
      'GET',
      '/transactions',
      200,
      pageJson([sellJson(3, station: 'New Station')]),
    );

    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(listQueries(api), [defaultQuery, defaultQuery]);
    expect(find.text('Sell · New Station'), findsOneWidget);
  });

  group('the filter sheet', () {
    Future<void> openFilter(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Filter'));
      await tester.pumpAndSettle();
    }

    Future<void> choose(WidgetTester tester, String from, String to) async {
      await tester.tap(find.text(from));
      await tester.pumpAndSettle();
      await tester.tap(find.text(to).last);
      await tester.pumpAndSettle();
    }

    Future<void> apply(WidgetTester tester) async {
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
    }

    testWidgets('narrows to a station', (tester) async {
      final api = transactionsApi();
      await openTransactions(tester, api);
      await openFilter(tester);
      await choose(tester, 'All stations', 'Mayangone Station');
      await apply(tester);

      expect(listQueries(api).last, {...defaultQuery, 'stationId': '2'});
    });

    testWidgets('offers a station added since Home loaded', (tester) async {
      final api = transactionsApi();
      await openTransactions(tester, api);
      api.on(
        'GET',
        '/options/stations',
        200,
        envelope([
          {'id': 1, 'name': 'Hlaing Station'},
          {'id': 3, 'name': 'Thingangyun Station'},
        ]),
      );
      await openFilter(tester);
      await choose(tester, 'All stations', 'Thingangyun Station');
      await apply(tester);

      expect(listQueries(api).last, {...defaultQuery, 'stationId': '3'});
    });

    testWidgets('narrows to a fuel type', (tester) async {
      final api = transactionsApi();
      await openTransactions(tester, api);
      await openFilter(tester);
      await choose(tester, 'All fuel types', 'Diesel');
      await apply(tester);

      expect(listQueries(api).last, {...defaultQuery, 'fuelType': 'diesel'});
    });

    testWidgets('narrows to a transaction type', (tester) async {
      final api = transactionsApi();
      await openTransactions(tester, api);
      await openFilter(tester);
      await choose(tester, 'All types', 'Buy');
      await apply(tester);

      expect(listQueries(api).last, {
        ...defaultQuery,
        'transactionType': 'buy',
      });
    });

    testWidgets('includes, or shows only, deleted transactions', (
      tester,
    ) async {
      final api = transactionsApi();
      await openTransactions(tester, api);
      await openFilter(tester);
      await tester.tap(find.text('Include'));
      await apply(tester);
      expect(listQueries(api).last, {...defaultQuery, 'trashed': 'with'});

      await openFilter(tester);
      await tester.tap(find.text('Only'));
      await apply(tester);
      expect(listQueries(api).last, {...defaultQuery, 'trashed': 'only'});
    });

    testWidgets('sets the period', (tester) async {
      final api = transactionsApi();
      await openTransactions(tester, api);
      await openFilter(tester);
      await tester.tap(find.text('1 Nov 2026 – 22 Nov 2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '10/05/2026');
      await tester.enterText(find.byType(TextField).last, '10/20/2026');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await apply(tester);

      expect(listQueries(api).last, {
        ...defaultQuery,
        'startDate': '2026-10-05',
        'endDate': '2026-10-20',
      });
    });

    testWidgets('keeps what was chosen when opened again', (tester) async {
      final api = transactionsApi();
      await openTransactions(tester, api);
      await openFilter(tester);
      await choose(tester, 'All types', 'Sell');
      await apply(tester);
      await openFilter(tester);
      await choose(tester, 'All fuel types', 'Premium');
      await apply(tester);

      expect(listQueries(api).last, {
        ...defaultQuery,
        'transactionType': 'sell',
        'fuelType': 'premium',
      });
    });
  });
}
