import 'package:flutter/material.dart';

import '../api/api_failure.dart';

/// What to tell the person about a failure no specific screen handles.
String failureMessage(Object error) => switch (error) {
  Offline() => 'No connection. Check your internet and try again.',
  RateLimited() => 'Too many attempts. Please wait a minute and try again.',
  ApiFailure(:final message?) => message,
  _ => 'Something went wrong. Please try again.',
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
            Text(failureMessage(error), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
