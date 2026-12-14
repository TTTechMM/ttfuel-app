import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show appFlavor;

/// The dev API on the host Mac, as the Android emulator sees it.
const devApiBaseUrl = 'http://10.0.2.2:3000/api/v1';

/// The dev API on the host Mac, as a browser on that Mac sees it (the Web
/// App run locally).
const devWebApiBaseUrl = 'http://localhost:3000/api/v1';

/// The production API. Prod takes its URL from here only.
const prodApiBaseUrl = 'https://ttfuel-api.tttech-myanmar.com/api/v1';

/// The API base URL for a build [flavor] (`dev` or `prod`; `null` when built
/// without one, which counts as dev). In dev an [override] from
/// `--dart-define=API_BASE_URL=…` wins, e.g. the Mac's LAN IP for a phone;
/// prod ignores it. [web] is the Web App, whose dev default is the Mac's
/// `localhost`.
String apiBaseUrlFor(String? flavor, {String override = '', bool web = false}) {
  if (flavor == 'prod') return prodApiBaseUrl;
  if (override.isNotEmpty) return override;
  return web ? devWebApiBaseUrl : devApiBaseUrl;
}

/// The flavor a build was made with. Android builds carry it as [appFlavor];
/// web builds have no flavors, so the Web App takes it from
/// `--dart-define=FLAVOR=prod`. `null` when neither is set.
String? flavorOf({String? platformFlavor, String define = ''}) =>
    platformFlavor ?? (define.isEmpty ? null : define);

/// The flavor this build was made with.
final String? buildFlavor = flavorOf(
  platformFlavor: appFlavor,
  define: const String.fromEnvironment('FLAVOR'),
);

/// The base URL this build talks to.
final String apiBaseUrl = apiBaseUrlFor(
  buildFlavor,
  override: const String.fromEnvironment('API_BASE_URL'),
  web: kIsWeb,
);
