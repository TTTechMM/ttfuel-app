import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show appBuildName, appBuildNumber;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../clock.dart';
import '../../flavor.dart';
import '../../running_on.dart';

/// The version this copy was built as: `version:` in pubspec.yaml, compiled in.
/// Only [build] decides whether the copy is Outdated.
typedef AppVersion = ({String name, int build});

final appVersionProvider = Provider<AppVersion>(
  (ref) => (
    name: appBuildName ?? '',
    build: int.tryParse(appBuildNumber ?? '') ?? 0,
  ),
);

/// Where the latest Android version is published: on TT Tech's site, beside
/// the APK, so both go live together. Moves with the site's address.
const androidPublishedVersionUrl =
    'https://tttech-myanmar.com/ttfuel/version.json';

/// The `version.json` naming the latest version for a build of [flavor]
/// running on [runningOn], or `null` when it never offers an update: a dev
/// build, or an Android browser, which only points to the Android app.
///
/// The Web App's is the one `flutter build web` puts beside it at [page]'s
/// address; the Android one has the same shape.
Uri? publishedVersionUrlFor({
  required String? flavor,
  required RunningOn runningOn,
  required Uri page,
}) {
  if (flavor != 'prod') return null;
  return switch (runningOn) {
    RunningOn.phone => Uri.parse(androidPublishedVersionUrl),
    RunningOn.browser => page.resolve('/version.json'),
    RunningOn.androidBrowser => null,
  };
}

final publishedVersionUrlProvider = Provider<Uri?>(
  (ref) => publishedVersionUrlFor(
    flavor: buildFlavor,
    runningOn: ref.watch(runningOnProvider),
    page: Uri.base,
  ),
);

/// Whether this copy of the app is Outdated. `false` until a check says so.
final outdatedProvider = NotifierProvider<OutdatedNotifier, bool>(
  OutdatedNotifier.new,
);

class OutdatedNotifier extends Notifier<bool> {
  static const _checkEvery = Duration(hours: 1);

  DateTime? _lastCheck;

  @override
  bool build() => false;

  /// Compares this build with the latest published one, at most once an hour.
  /// A check that fails changes nothing and shows nothing: the next one will
  /// do.
  Future<void> check() async {
    final url = ref.read(publishedVersionUrlProvider);
    if (url == null) return;
    final now = ref.read(clockProvider)();
    final last = _lastCheck;
    if (last != null && now.difference(last) < _checkEvery) return;
    _lastCheck = now;

    final published = await _publishedBuildNumber(url);
    if (published == null || !ref.mounted) return;
    state = published > ref.read(appVersionProvider).build;
  }

  Future<int?> _publishedBuildNumber(Uri url) async {
    final dio = Dio(
      BaseOptions(
        connectTimeout: connectTimeout,
        receiveTimeout: connectTimeout,
      ),
    );
    final adapter = ref.read(httpAdapterProvider);
    if (adapter != null) dio.httpClientAdapter = adapter;
    try {
      final response = await dio.getUri<Object?>(url);
      return switch (response.data) {
        {'build_number': final String number} => int.tryParse(number),
        _ => null,
      };
    } on DioException {
      return null;
    }
  }
}
