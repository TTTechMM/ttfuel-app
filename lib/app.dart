import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/app_version/outdated.dart';
import 'features/home/home_screen.dart';
import 'l10n/app_localizations.dart';
import 'language.dart';
import 'router.dart';
import 'running_on.dart';
import 'session/session.dart';
import 'theme.dart';

/// Riverpod's `retry`: never retry a failed provider on its own. A failure
/// shows at once with a Retry button (ADR-0001), instead of the app spinning
/// through ten backed-off attempts first.
Duration? noAutomaticRetry(int retryCount, Object error) => null;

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
    _lifecycle = AppLifecycleListener(onResume: _resumed);
    _checkVersion();
  }

  void _checkVersion() =>
      unawaited(ref.read(outdatedProvider.notifier).check());

  /// Looks for a newer version, renews the session, then reloads Home, which may be stale after time
  /// away: stations, tanks or transactions may have been added elsewhere.
  /// Renewing first keeps the reloads from racing it with an expired token.
  Future<void> _resumed() async {
    _checkVersion();
    await ref.read(sessionProvider.notifier).renew();
    if (!mounted) return;
    for (final provider in homeProviders) {
      ref.invalidate(provider);
    }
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
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      routerConfig: ref.watch(routerProvider),
      builder: ref.watch(runningOnProvider) == RunningOn.browser
          ? (context, child) => PhoneWidth(child: child!)
          : null,
    );
  }
}

/// The Web App on a screen wider than a phone: the phone layout in a centered
/// column, on the brand blue.
class PhoneWidth extends StatelessWidget {
  const PhoneWidth({super.key, required this.child});

  /// The widest the app is laid out, in logical pixels.
  static const maxWidth = 480.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= maxWidth) return child;
    return ColoredBox(
      color: brandBlue,
      child: Center(
        child: SizedBox(
          width: maxWidth,
          child: MediaQuery(
            data: media.copyWith(size: Size(maxWidth, media.size.height)),
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}
