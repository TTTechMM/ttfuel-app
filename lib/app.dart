import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'l10n/app_localizations.dart';
import 'language.dart';
import 'router.dart';
import 'session/session.dart';

/// Riverpod's `retry`: never retry a failed provider on its own. A failure
/// shows at once with a Retry button (ADR-0001), instead of the app spinning
/// through ten backed-off attempts first.
Duration? noAutomaticRetry(int retryCount, Object error) => null;

/// Bundled so Burmese renders the same on every phone (see pubspec.yaml).
const appFontFamily = 'NotoSansMyanmar';

class TtFuelApp extends ConsumerStatefulWidget {
  const TtFuelApp({super.key});

  @override
  ConsumerState<TtFuelApp> createState() => _TtFuelAppState();
}

class _TtFuelAppState extends ConsumerState<TtFuelApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(sessionProvider.notifier).renew(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(currentLanguageProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => L10n.of(context).appTitle,
      locale: language.locale,
      supportedLocales: L10n.supportedLocales,
      localizationsDelegates: L10n.localizationsDelegates,
      theme: ThemeData(fontFamily: appFontFamily),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
