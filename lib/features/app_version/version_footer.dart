import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/l10n.dart';
import '../../running_on.dart';
import '../transactions/open_transaction_forms.dart';
import '../web/use_android_app_screen.dart';
import 'outdated.dart';
import 'reload_page.dart';

/// Opens a link in the phone's browser; `false` when it can't. Tests replace
/// it.
final openInBrowserProvider = Provider<Future<bool> Function(Uri)>(
  (ref) => (url) async {
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } on PlatformException {
      return false;
    }
  },
);

/// Reloads the Web App's page. Tests replace it.
final reloadPageProvider = Provider<void Function()>((ref) => reloadPage);

/// This build's version and, when it is Outdated, the offer to update.
class VersionFooter extends ConsumerWidget {
  const VersionFooter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final version = ref.watch(appVersionProvider);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          if (ref.watch(outdatedProvider)) ...[
            Text(l10n.newVersionAvailable, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: () => _update(context, ref),
              child: Text(l10n.updateApp),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            l10n.appVersion(version.name, version.build),
            textAlign: TextAlign.center,
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  /// The Android app's update is a download; the Web App's is a reload, which
  /// loses a transaction still being entered, so that asks first.
  Future<void> _update(BuildContext context, WidgetRef ref) async {
    if (ref.read(runningOnProvider) == RunningOn.phone) {
      final messenger = ScaffoldMessenger.of(context);
      final opened = await ref.read(openInBrowserProvider)(
        Uri.parse(androidAppDownloadUrl),
      );
      if (!opened) {
        // Nothing on the phone opens links: show the address to type in.
        messenger.showSnackBar(
          const SnackBar(content: Text(androidAppDownloadUrl)),
        );
      }
      return;
    }
    final reload = ref.read(reloadPageProvider);
    if (ref.read(openTransactionFormsProvider).any) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          content: Text(dialog.l10n.updateLosesUnsaved),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(false),
              child: Text(dialog.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialog).pop(true),
              child: Text(dialog.l10n.updateApp),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    reload();
  }
}
