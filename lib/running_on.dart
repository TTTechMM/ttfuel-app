import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where the app is running: installed on a phone, or as the Web App in a
/// browser.
enum RunningOn {
  /// The installed Mobile App.
  phone,

  /// The Web App in a browser on an Android phone, which is sent to the
  /// Android app instead.
  androidBrowser,

  /// The Web App in any other browser: iPhone, iPad, Mac, Windows.
  browser,
}

/// On web, Flutter reads [platform] from the browser's user agent. That
/// steers people, it doesn't secure anything: "Desktop site" in Chrome on
/// Android reports a Linux PC.
RunningOn runningOnFor({required bool web, required TargetPlatform platform}) {
  if (!web) return RunningOn.phone;
  return platform == TargetPlatform.android
      ? RunningOn.androidBrowser
      : RunningOn.browser;
}

final runningOnProvider = Provider<RunningOn>(
  (ref) => runningOnFor(web: kIsWeb, platform: defaultTargetPlatform),
);
