import 'package:flutter/services.dart' show appFlavor;

/// The dev API on the host Mac, as the Android emulator sees it.
const devApiBaseUrl = 'http://10.0.2.2:3000/api/v1';

/// PLACEHOLDER: the production API isn't hosted yet. Replace this with the
/// real HTTPS URL once it is supplied; prod takes its URL from here only.
/// While the word PLACEHOLDER stays in this file, prod release builds print
/// a warning (android/app/build.gradle.kts).
const prodApiBaseUrl = 'https://api.ttfuel.example/api/v1';

/// The API base URL for a build [flavor] (`dev` or `prod`; `null` when built
/// without one, which counts as dev). In dev an [override] from
/// `--dart-define=API_BASE_URL=…` wins, e.g. the Mac's LAN IP for a phone;
/// prod ignores it.
String apiBaseUrlFor(String? flavor, {String override = ''}) {
  if (flavor == 'prod') return prodApiBaseUrl;
  return override.isNotEmpty ? override : devApiBaseUrl;
}

/// The base URL this build talks to.
final String apiBaseUrl = apiBaseUrlFor(
  appFlavor,
  override: const String.fromEnvironment('API_BASE_URL'),
);
