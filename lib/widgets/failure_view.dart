import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_failure.dart';
import '../l10n/l10n.dart';

/// What to tell the person about a failure no specific screen handles.
/// The API's own message is already in the app language (`Accept-Language`).
String failureMessage(L10n l10n, Object error) => switch (error) {
  Offline() => l10n.noConnection,
  RateLimited() => l10n.tooManyAttempts,
  ApiFailure(:final message?) => message,
  _ => l10n.somethingWentWrong,
};

/// A full-screen failure with a Retry button.
class FailureView extends StatelessWidget {
  const FailureView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              error is Offline ? Icons.wifi_off : Icons.error_outline,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              failureMessage(context.l10n, error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(context.l10n.retry)),
          ],
        ),
      ),
    );
  }
}

/// Under a picker whose choices failed to load: why, with Retry. Nothing
/// while they load or once they have loaded.
class PickerLoadFailure extends StatelessWidget {
  const PickerLoadFailure({
    super.key,
    required this.options,
    required this.onRetry,
  });

  final AsyncValue<Object?> options;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (!options.hasError || options.isLoading) return const SizedBox.shrink();
    return Row(
      children: [
        Expanded(
          child: Text(
            failureMessage(context.l10n, options.error!),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
        TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
      ],
    );
  }
}

/// [picker] with a [PickerLoadFailure] for its [options] under it.
class RetryablePicker extends StatelessWidget {
  const RetryablePicker({
    super.key,
    required this.options,
    required this.onRetry,
    required this.picker,
  });

  final AsyncValue<Object?> options;
  final VoidCallback onRetry;
  final Widget picker;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      picker,
      PickerLoadFailure(options: options, onRetry: onRetry),
    ],
  );
}
