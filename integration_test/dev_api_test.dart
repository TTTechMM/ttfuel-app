// Hand-run integration test against the dev API. Never part of `flutter test`
// or CI: it signs in with real accounts and changes dev data. See README.md,
// "Integration test against the dev API", for how to run it.
//
// Accounts and fixture names come from integration_test/dev_accounts.json
// (git-ignored), passed with --dart-define-from-file. Its shape is in
// integration_test/dev_accounts.example.json.

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ttfuel_app/app.dart';
import 'package:ttfuel_app/language.dart';
import 'package:ttfuel_app/session/token_store.dart';
import 'package:ttfuel_app/widgets/tank_bar.dart';

import 'support/stores.dart';

const _config = {
  'OWNER_LOGIN': String.fromEnvironment('OWNER_LOGIN'),
  'OWNER_PASSWORD': String.fromEnvironment('OWNER_PASSWORD'),
  'MANAGER_LOGIN': String.fromEnvironment('MANAGER_LOGIN'),
  'MANAGER_PASSWORD': String.fromEnvironment('MANAGER_PASSWORD'),
  'STATION': String.fromEnvironment('STATION'),
  'FUEL_TANK': String.fromEnvironment('FUEL_TANK'),
  'FUEL_PUMP': String.fromEnvironment('FUEL_PUMP'),
};

final _station = _config['STATION']!;
final _fuelTank = _config['FUEL_TANK']!;
final _fuelPump = _config['FUEL_PUMP']!;

/// How long one step may wait on the dev API.
const _timeout = Duration(seconds: 30);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    final missing = [
      for (final MapEntry(:key, :value) in _config.entries)
        if (value.isEmpty) key,
    ];
    if (missing.isNotEmpty) {
      fail(
        'Missing ${missing.join(', ')}. Copy '
        'integration_test/dev_accounts.example.json to '
        'integration_test/dev_accounts.json, fill it in, and run with '
        '--dart-define-from-file=integration_test/dev_accounts.json '
        '(see README.md).',
      );
    }
  });

  for (final role in ['owner', 'manager']) {
    testWidgets(
      'the $role records a buy, a sell and an expense, sees stock change on '
      'Home, deletes transactions, and adds then deactivates an employee',
      (tester) async {
        final run = _Run(tester, role);
        await run.signIn();
        await run.journeys();
      },
      timeout: const Timeout(Duration(minutes: 10)),
    );
  }

  testWidgets(
    'the owner stays signed in when the app starts again, until signing out',
    (tester) async {
      // The device's real storage: the Keystore on Android, browser storage
      // for the Web App (ADR "Web App keeps its sign-in in browser storage").
      await SecureTokenStore().clear();
      final run = _Run(tester, 'owner', realStorage: true);
      await run.signIn();

      await run.startAgain();
      await run.waitFor(find.byType(NavigationBar));

      await run.openTab('More');
      await tester.tap(find.text('Sign out'));
      await run.waitFor(fieldLabelled('Email or phone'));

      await run.startAgain();
      await run.waitFor(fieldLabelled('Email or phone'));
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}

class _Run {
  _Run(this.tester, this.role, {this.realStorage = false});

  final WidgetTester tester;
  final String role;

  /// Keep the session in the device's real storage instead of in memory.
  final bool realStorage;

  /// Marks everything this run creates, so it can be found again in dev data.
  final stamp = DateTime.now().millisecondsSinceEpoch.toString();

  String note(String what) => 'Integration test $stamp $what';
  String get employeeName => 'Integration test employee $stamp';
  // Employees are exempt from phone uniqueness, but keep it distinct anyway.
  String get employeePhone => '09${stamp.substring(stamp.length - 9)}';

  /// Starts the app. Real HTTP and clock, in English so the finders below
  /// read the same every time. The session is fresh and signed out each run,
  /// unless [realStorage] keeps it on the device.
  Future<void> _start() => tester.pumpWidget(
    ProviderScope(
      retry: noAutomaticRetry,
      overrides: [
        if (!realStorage)
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
        languageStoreProvider.overrideWithValue(
          InMemoryLanguageStore(AppLanguage.en),
        ),
      ],
      child: const TtFuelApp(),
    ),
  );

  /// Closes the app and starts it again, as a reload does in a browser.
  Future<void> startAgain() async {
    await tester.pumpWidget(const SizedBox());
    await _start();
  }

  Future<void> signIn() async {
    await _start();
    await waitFor(fieldLabelled('Email or phone'));

    await tester.enterText(
      fieldLabelled('Email or phone'),
      _config['${role.toUpperCase()}_LOGIN']!,
    );
    await tester.enterText(
      fieldLabelled('Password'),
      _config['${role.toUpperCase()}_PASSWORD']!,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await waitFor(find.byType(NavigationBar));
  }

  Future<void> journeys() async {
    await openTab('Home');
    final before = await stockOnHome();

    // A buy adds its liters to the tank, and deleting it takes them away.
    await record('Buy', () async {
      await choose('Station', _station);
      await choose('Fuel tank', _fuelTank);
      await tester.enterText(fieldLabelled('Liter price'), '1000');
      await tester.enterText(fieldLabelled('Total liters'), '1');
      await tester.enterText(fieldLabelled('Note'), note('buy'));
    });
    await openTab('Home');
    await waitForStock(before + Decimal.one);

    await deleteTransaction('Buy · $_station', note('buy'));
    await openTab('Home');
    await waitForStock(before);

    // An employee to record the sell against.
    await openUsers();
    await tester.tap(find.text('Add user'));
    await waitFor(fieldLabelled('Name'));
    await tester.enterText(fieldLabelled('Name'), employeeName);
    await tester.enterText(fieldLabelled('Phone'), employeePhone);
    // An employee belongs to a station (Station Access).
    await choose('Station', _station);
    await save();
    await waitForSnackBar('User added.');

    await record('Sell', () async {
      await choose('Station', _station);
      await choose('Fuel pump', _fuelPump);
      await choose('Employee (optional)', employeeName);
      await tester.enterText(fieldLabelled('Liter price'), '1000');
      await tester.enterText(fieldLabelled('Total liters'), '1');
      await tester.enterText(fieldLabelled('Note'), note('sell'));
    });

    // An owner's expense starts Company-level; a manager's needs a station.
    await record('Expense', () async {
      if (role == 'manager') await choose('Station', _station);
      await tester.enterText(fieldLabelled('Total amount'), '1000');
      await tester.enterText(fieldLabelled('Note'), note('expense'));
    });

    // Leave the dev stock and totals as they were.
    await deleteTransaction(
      'Expense · ${role == 'owner' ? 'Company-level' : _station}',
      note('expense'),
    );
    await deleteTransaction('Sell · $_station', note('sell'));

    await openUsers();
    await tester.enterText(find.byType(TextField), employeeName);
    // The search box holds the name too, so tap the list row.
    final row = find.widgetWithText(ListTile, employeeName);
    await waitFor(row);
    expect(
      find.descendant(
        of: row,
        matching: find.textContaining('Employee · $_station'),
      ),
      findsOneWidget,
      reason: "The employee's row should show the station they belong to.",
    );
    await tester.tap(row);
    await waitFor(find.text('Make inactive'));
    await tester.tap(find.text('Make inactive'));
    await waitForSnackBar('$employeeName is now inactive.');
    expect(find.text('Inactive'), findsOneWidget);

    // A manager's Profile lists the stations they run; an owner's has none.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Profile'));
    await waitFor(find.widgetWithText(FilledButton, 'Save'));
    if (role == 'manager') {
      final profile = find.byType(Scrollable).last;
      for (final text in ['Your stations', _station]) {
        await tester.scrollUntilVisible(
          find.text(text),
          100,
          scrollable: profile,
        );
      }
    } else {
      expect(find.text('Your stations'), findsNothing);
    }
  }

  // Navigation.

  Future<void> openTab(String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The Users list, wherever the More tab was left.
  Future<void> openUsers() async {
    await openTab('More');
    final usersTile = find.widgetWithText(ListTile, 'Users');
    if (usersTile.evaluate().isNotEmpty) {
      await tester.tap(usersTile);
      await tester.pumpAndSettle();
    }
    await waitFor(find.text('Add user'));
  }

  // Transactions.

  /// Opens the [type] form from Transactions, lets [fill] fill it in, saves
  /// and waits until the API has recorded it.
  Future<void> record(String type, Future<void> Function() fill) async {
    await openTab('Transactions');
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, type));
    await waitFor(find.text('New $type'));
    await fill();
    await tester.pump();
    await save();
    await waitForSnackBar('Transaction recorded.');
    expect(find.text('New $type'), findsNothing);
  }

  /// Opens the newest transaction listed as [title], checks it is this run's
  /// by its [note], and deletes it.
  Future<void> deleteTransaction(String title, String note) async {
    await openTab('Transactions');
    await waitFor(find.text(title));
    await tester.tap(find.text(title).first);
    await waitFor(find.byTooltip('Delete transaction'));
    expect(
      find.text(note),
      findsOneWidget,
      reason: 'The newest "$title" should be the one this run recorded.',
    );
    await tester.tap(find.byTooltip('Delete transaction'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    await waitForSnackBar('Transaction deleted.');
  }

  // Home.

  Finder get _tankStock {
    final stationCard = find.ancestor(
      of: find.text(_station),
      matching: find.byType(Card),
    );
    final tankBar = find.ancestor(
      of: find.descendant(of: stationCard, matching: find.text(_fuelTank)),
      matching: find.byType(TankBar),
    );
    return find.descendant(of: tankBar, matching: find.textContaining(' / '));
  }

  /// The tank's current amount as Home shows it (`1,250.5 L / 5,000 L`).
  Future<Decimal> stockOnHome() async {
    await waitFor(_tankStock);
    final shown = tester.widget<Text>(_tankStock.first).data!;
    return Decimal.parse(
      shown.split(' / ').first.replaceAll(' L', '').replaceAll(',', ''),
    );
  }

  /// Waits for Home to reload and show [expected] in the tank.
  Future<void> waitForStock(Decimal expected) async {
    final end = DateTime.now().add(_timeout);
    var shown = await stockOnHome();
    while (shown != expected) {
      if (DateTime.now().isAfter(end)) {
        fail('$_fuelTank at $_station shows $shown L on Home, not $expected L');
      }
      await tester.pump(const Duration(milliseconds: 200));
      shown = await stockOnHome();
    }
  }

  // Forms.

  /// Picks [option] in the dropdown labelled [label], once its options have
  /// loaded from the API. An option the API labels "`<option>` (…)", like a
  /// fuel pump shown with its tank, matches too.
  Future<void> choose(String label, String option) async {
    final end = DateTime.now().add(_timeout);
    while (true) {
      await tester.ensureVisible(find.text(label).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).first);
      await tester.pumpAndSettle();
      final inMenu = find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data == option ||
                (widget.data?.startsWith('$option (') ?? false)),
      );
      if (inMenu.evaluate().isEmpty) {
        try {
          await tester.scrollUntilVisible(
            inMenu,
            100,
            scrollable: find.byType(Scrollable).last,
          );
        } on StateError {
          // Not in the menu (yet).
        }
      }
      if (inMenu.evaluate().isNotEmpty) {
        await tester.tap(inMenu.last);
        await tester.pumpAndSettle();
        return;
      }
      // The options may still be loading: close the menu and try again.
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      if (DateTime.now().isAfter(end)) {
        fail('"$option" is not offered under "$label"');
      }
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  /// Taps the form's Save button. The on-screen keyboard, still up from the
  /// last field, can cover it, so close it first and tap the button itself.
  Future<void> save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
  }

  // Waiting on the dev API.

  Future<void> waitFor(Finder finder) async {
    final end = DateTime.now().add(_timeout);
    while (finder.evaluate().isEmpty) {
      if (DateTime.now().isAfter(end)) fail('Timed out waiting for $finder');
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pumpAndSettle();
  }

  /// Waits for the snack bar [message], then for it to go, so the next step
  /// can't mistake it for its own.
  Future<void> waitForSnackBar(String message) async {
    await waitFor(find.text(message));
    final end = DateTime.now().add(_timeout);
    while (find.text(message).evaluate().isNotEmpty) {
      if (DateTime.now().isAfter(end)) fail('"$message" never went away');
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pumpAndSettle();
  }
}
