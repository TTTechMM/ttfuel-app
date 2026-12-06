import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/app.dart';
import 'package:ttfuel_app/features/web/use_android_app_screen.dart';
import 'package:ttfuel_app/running_on.dart';

import 'support/harness.dart';

/// Where the website's "Reset in your browser" sends an owner, and where the
/// email's own link points (with its trailing slash).
const _browserResetLink = '/ttfuel/reset-password?token=abc123';
const _emailResetLink = '/ttfuel/reset-password/?token=abc123';

const _invalidLink = {
  'message': 'Validation failed',
  'errors': {
    'token': ['This password reset link is invalid or has expired.'],
  },
};

void main() {
  group('which device opens the Web App', () {
    test('an installed app is the phone app, whatever its platform', () {
      for (final platform in TargetPlatform.values) {
        expect(runningOnFor(web: false, platform: platform), RunningOn.phone);
      }
    });

    test('a browser on Android is an Android browser', () {
      expect(
        runningOnFor(web: true, platform: TargetPlatform.android),
        RunningOn.androidBrowser,
      );
    });

    test('a browser on iPhone, iPad, Mac or a PC is let in', () {
      for (final platform in [
        TargetPlatform.iOS,
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      ]) {
        expect(runningOnFor(web: true, platform: platform), RunningOn.browser);
      }
    });
  });

  group('in a browser on an Android phone', () {
    testWidgets('sends the user to the Android app, with no sign-in', (
      tester,
    ) async {
      usePhoneScreen(tester);
      await pumpApp(
        tester,
        api: FakeApi(),
        runningOn: RunningOn.androidBrowser,
      );

      expect(find.text('Use the TT Fuel Android app'), findsOneWidget);
      expect(find.text(androidAppDownloadUrl), findsOneWidget);
      expect(fieldLabelled('Email or phone'), findsNothing);
    });

    testWidgets('a reset link shows the same, not the reset screen', (
      tester,
    ) async {
      tester.binding.platformDispatcher.defaultRouteNameTestValue =
          _browserResetLink;
      addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
      );

      await pumpApp(
        tester,
        api: FakeApi(),
        runningOn: RunningOn.androidBrowser,
      );

      expect(find.text('Use the TT Fuel Android app'), findsOneWidget);
      expect(find.text('Create new password'), findsNothing);
    });

    testWidgets('a signed-in session still shows only the Android screen', (
      tester,
    ) async {
      final api = FakeApi()
        ..on('POST', '/auth/refresh', 200, renewedTokenJson)
        ..on('GET', '/auth/me', 200, meJson());
      await pumpApp(
        tester,
        api: api,
        tokens: InMemoryTokenStore(signedInTokens),
        runningOn: RunningOn.androidBrowser,
      );
      await openLink(tester, '/home');

      expect(find.text('Use the TT Fuel Android app'), findsOneWidget);
    });
  });

  group('in any other browser', () {
    testWidgets('opens to sign-in', (tester) async {
      await pumpApp(tester, api: FakeApi(), runningOn: RunningOn.browser);

      expect(fieldLabelled('Email or phone'), findsOneWidget);
      expect(find.text('Use the TT Fuel Android app'), findsNothing);
    });

    testWidgets('the Android screen\'s address leads to sign-in instead', (
      tester,
    ) async {
      await pumpApp(tester, api: FakeApi(), runningOn: RunningOn.browser);
      await openLink(tester, UseAndroidAppScreen.location);

      expect(fieldLabelled('Email or phone'), findsOneWidget);
    });

    for (final link in [_browserResetLink, _emailResetLink]) {
      testWidgets('a reset link $link opens the reset screen', (tester) async {
        tester.binding.platformDispatcher.defaultRouteNameTestValue = link;
        addTearDown(
          tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
        );

        await pumpApp(tester, api: FakeApi(), runningOn: RunningOn.browser);

        expect(find.text('Create new password'), findsOneWidget);
      });
    }

    testWidgets('an expired link says so, as on the phone', (tester) async {
      final api = FakeApi()
        ..on('POST', '/auth/password-reset/confirm', 400, _invalidLink);
      await pumpApp(tester, api: api, runningOn: RunningOn.browser);
      await openLink(tester, _browserResetLink);

      await tester.enterText(fieldLabelled('New password'), 'new-password');
      await tester.enterText(
        fieldLabelled('Confirm new password'),
        'new-password',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save new password'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'This link has expired or was already used. Ask for a new one.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a wide screen shows the phone layout in a centered column', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1440, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpApp(tester, api: FakeApi(), runningOn: RunningOn.browser);

      final scaffold = tester.getRect(find.byType(Scaffold).first);
      expect(scaffold.width, PhoneWidth.maxWidth);
      expect(scaffold.center.dx, 720);
    });

    testWidgets('a phone-sized browser uses the whole width', (tester) async {
      usePhoneScreen(tester);
      await pumpApp(tester, api: FakeApi(), runningOn: RunningOn.browser);

      expect(tester.getRect(find.byType(Scaffold).first).width, 360);
    });
  });

  testWidgets('the installed app ignores wide screens, as before', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1440, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpApp(tester, api: FakeApi());

    expect(tester.getRect(find.byType(Scaffold).first).width, 1440);
  });
}
