import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/api/api_client.dart';
import 'package:ttfuel_app/app.dart';
import 'package:ttfuel_app/clock.dart';
import 'package:ttfuel_app/features/app_version/outdated.dart';
import 'package:ttfuel_app/features/app_version/version_footer.dart';
import 'package:ttfuel_app/features/web/use_android_app_screen.dart';
import 'package:ttfuel_app/language.dart';
import 'package:ttfuel_app/running_on.dart';
import 'package:ttfuel_app/session/token_store.dart';

import 'support/harness.dart';
import 'support/transactions.dart';

const _versionPath = '/ttfuel/version.json';
const _notice = 'A new version is available.';
const _losesUnsaved =
    "Update now? What you've entered but not saved will be lost.";

Map<String, Object?> _published(int build) => {
  'version': '1.0.0',
  'build_number': '$build',
};

/// The app as build 2 of a prod release, with the phone and browser it
/// reaches out to replaced.
class _Release {
  _Release(this.api);

  final FakeApi api;
  final opened = <Uri>[];
  int reloads = 0;
  bool canOpen = true;
  DateTime now = fixedNow;

  int get checks => api.sent('GET', _versionPath).length;

  Future<void> pump(
    WidgetTester tester, {
    RunningOn runningOn = RunningOn.phone,
    bool signedIn = false,
    AppLanguage language = AppLanguage.en,
  }) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(
      ProviderScope(
        retry: noAutomaticRetry,
        overrides: [
          httpAdapterProvider.overrideWithValue(api),
          tokenStoreProvider.overrideWithValue(
            InMemoryTokenStore(signedIn ? signedInTokens : null),
          ),
          languageStoreProvider.overrideWithValue(
            InMemoryLanguageStore(language),
          ),
          clockProvider.overrideWithValue(() => now),
          runningOnProvider.overrideWithValue(runningOn),
          appVersionProvider.overrideWithValue((name: '1.0.0', build: 2)),
          publishedVersionUrlProvider.overrideWithValue(
            Uri.parse('https://example.test$_versionPath'),
          ),
          openInBrowserProvider.overrideWithValue((url) async {
            opened.add(url);
            return canOpen;
          }),
          reloadPageProvider.overrideWithValue(() => reloads++),
        ],
        child: const TtFuelApp(),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _tapUpdate(WidgetTester tester) async {
  final button = find.widgetWithText(FilledButton, 'Update');
  await tester.ensureVisible(button.last);
  await tester.tap(button.last);
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Future<void> _openExpenseForm(WidgetTester tester) async {
  await _openTab(tester, 'Transactions');
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Expense').last);
  await tester.pumpAndSettle();
  expect(find.text('New Expense'), findsOneWidget);
}

void main() {
  group('where the latest version is published', () {
    Uri? url(String? flavor, RunningOn runningOn) => publishedVersionUrlFor(
      flavor: flavor,
      runningOn: runningOn,
      page: Uri.parse('https://app.example/more?x=1'),
    );

    test('the Android app: beside the APK on the website', () {
      expect(
        url('prod', RunningOn.phone),
        Uri.parse('https://tttech-myanmar.com/ttfuel/version.json'),
      );
    });

    test('the Web App: at its own address', () {
      expect(
        url('prod', RunningOn.browser),
        Uri.parse('https://app.example/version.json'),
      );
    });

    test('dev builds and Android browsers never look', () {
      expect(url('prod', RunningOn.androidBrowser), isNull);
      for (final runningOn in RunningOn.values) {
        expect(url('dev', runningOn), isNull);
        expect(url(null, runningOn), isNull);
      }
    });
  });

  group('sign-in', () {
    testWidgets('shows only the version when up to date', (tester) async {
      final release = _Release(
        FakeApi()..on('GET', _versionPath, 200, _published(2)),
      );
      await release.pump(tester);
      await tester.ensureVisible(find.byType(VersionFooter));

      expect(find.text('Version 1.0.0 (2)'), findsOneWidget);
      expect(find.text(_notice), findsNothing);
      expect(release.checks, 1);
    });

    testWidgets('outdated on Android: Update opens the download page', (
      tester,
    ) async {
      final release = _Release(
        FakeApi()..on('GET', _versionPath, 200, _published(3)),
      );
      await release.pump(tester);
      expect(find.text(_notice), findsOneWidget);
      await _tapUpdate(tester);

      expect(release.opened, [Uri.parse(androidAppDownloadUrl)]);
      expect(release.reloads, 0);
      expect(find.text(androidAppDownloadUrl), findsNothing);
    });

    testWidgets('a phone that cannot open links is shown the address', (
      tester,
    ) async {
      final release = _Release(
        FakeApi()..on('GET', _versionPath, 200, _published(3)),
      )..canOpen = false;
      await release.pump(tester);
      await _tapUpdate(tester);

      expect(find.text(androidAppDownloadUrl), findsOneWidget);
    });

    testWidgets('outdated in a browser: Update reloads the page', (
      tester,
    ) async {
      final release = _Release(
        FakeApi()..on('GET', _versionPath, 200, _published(3)),
      );
      await release.pump(tester, runningOn: RunningOn.browser);
      await _tapUpdate(tester);

      expect(release.reloads, 1);
      expect(release.opened, isEmpty);
    });

    testWidgets('reads in Burmese without overflowing', (tester) async {
      final release = _Release(
        FakeApi()..on('GET', _versionPath, 200, _published(3)),
      );
      await release.pump(tester, language: AppLanguage.my);
      await tester.ensureVisible(find.byType(VersionFooter));

      expect(find.text('ဗားရှင်း 1.0.0 (2)'), findsOneWidget);
      expect(find.text('ဗားရှင်းအသစ် ရနိုင်ပါပြီ။'), findsOneWidget);
      expect(find.text('အပ်ဒိတ်လုပ်ရန်'), findsOneWidget);
    });
  });

  group('a check that fails shows only the version', () {
    final failures = {
      'offline': FakeApi()..offline('GET', _versionPath),
      'a missing file': FakeApi()..on('GET', _versionPath, 404, {}),
      'an unreadable file': FakeApi()..on('GET', _versionPath, 200, ['?']),
      'a build number that is no number': FakeApi()
        ..on('GET', _versionPath, 200, {'build_number': 'x'}),
    };
    for (final MapEntry(key: name, value: api) in failures.entries) {
      testWidgets(name, (tester) async {
        final release = _Release(api);
        await release.pump(tester);

        expect(release.checks, 1);
        expect(find.text(_notice), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('checks again on return, at most once an hour', (tester) async {
    final release = _Release(
      FakeApi()..on('GET', _versionPath, 200, _published(2)),
    );
    await release.pump(tester);
    release.api.on('GET', _versionPath, 200, _published(3));

    release.now = fixedNow.add(const Duration(minutes: 59));
    await leaveAndReturn(tester);
    expect(release.checks, 1);
    expect(find.text(_notice), findsNothing);

    release.now = fixedNow.add(const Duration(hours: 1));
    await leaveAndReturn(tester);
    expect(release.checks, 2);
    expect(find.text(_notice), findsOneWidget);
  });

  group('signed in', () {
    testWidgets('More shows the version, and no dot, when up to date', (
      tester,
    ) async {
      final release = _Release(
        transactionsApi()..on('GET', _versionPath, 200, _published(2)),
      );
      await release.pump(tester, signedIn: true);
      expect(find.byType(Badge), findsNothing);
      await _openTab(tester, 'More');
      await tester.scrollUntilVisible(find.text('Version 1.0.0 (2)'), 100);

      expect(find.text(_notice), findsNothing);
    });

    testWidgets('outdated: a dot on the More tab, and the update inside', (
      tester,
    ) async {
      final release = _Release(
        transactionsApi()..on('GET', _versionPath, 200, _published(3)),
      );
      await release.pump(tester, signedIn: true);

      expect(
        find.descendant(
          of: find.byType(Badge),
          matching: find.byIcon(Icons.menu),
        ),
        findsOneWidget,
      );
      await _openTab(tester, 'More');
      await _tapUpdate(tester);
      expect(release.opened, [Uri.parse(androidAppDownloadUrl)]);
    });

    testWidgets('in a browser, asks before losing an open transaction form', (
      tester,
    ) async {
      final release = _Release(
        transactionsApi()..on('GET', _versionPath, 200, _published(3)),
      );
      await release.pump(tester, signedIn: true, runningOn: RunningOn.browser);
      await _openExpenseForm(tester);
      await _openTab(tester, 'More');

      await _tapUpdate(tester);
      expect(find.text(_losesUnsaved), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(release.reloads, 0);

      await _tapUpdate(tester);
      await _tapUpdate(tester); // the dialog's own Update
      expect(release.reloads, 1);
    });

    testWidgets('in a browser, reloads at once after the form is closed', (
      tester,
    ) async {
      final release = _Release(
        transactionsApi()..on('GET', _versionPath, 200, _published(3)),
      );
      await release.pump(tester, signedIn: true, runningOn: RunningOn.browser);
      await _openExpenseForm(tester);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await _openTab(tester, 'More');
      await _tapUpdate(tester);

      expect(find.text(_losesUnsaved), findsNothing);
      expect(release.reloads, 1);
    });
  });
}
