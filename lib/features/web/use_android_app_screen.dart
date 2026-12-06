import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';

/// Where the Android app is downloaded: the TT Fuel page on TT Tech's site.
/// Moves with the site's address.
const androidAppDownloadUrl =
    'https://tttech-website-yvzi.vercel.app/ttfuel/#download';

/// All the Web App shows in a browser on an Android phone: Android users get
/// the Android app instead.
class UseAndroidAppScreen extends StatelessWidget {
  const UseAndroidAppScreen({super.key});

  static const location = '/use-android-app';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  'assets/branding/logo_primary.png',
                  height: 120,
                  semanticLabel: l10n.appTitle,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(l10n.useAndroidAppTitle, style: textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text(l10n.useAndroidAppBody),
            const SizedBox(height: 12),
            SelectableText(
              androidAppDownloadUrl,
              style: textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
