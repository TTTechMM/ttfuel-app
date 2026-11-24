import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../language.dart';

/// Picks the app language. The switch takes effect at once.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  /// The route's path under the More tab.
  static const path = 'language';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(currentLanguageProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.language)),
      body: RadioGroup<AppLanguage>(
        groupValue: current,
        onChanged: (language) {
          if (language != null) {
            ref.read(languageProvider.notifier).choose(language);
          }
        },
        child: ListView(
          children: [
            for (final language in AppLanguage.values)
              RadioListTile<AppLanguage>(
                value: language,
                title: Text(language.nativeName),
              ),
          ],
        ),
      ),
    );
  }
}
