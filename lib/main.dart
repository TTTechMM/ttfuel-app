import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';

void main() {
  // The Web App's addresses are plain paths (no `#`), so a Password Reset
  // Link's `/ttfuel/reset-password?token=…` opens the reset screen.
  usePathUrlStrategy();
  runApp(const ProviderScope(retry: noAutomaticRetry, child: TtFuelApp()));
}
