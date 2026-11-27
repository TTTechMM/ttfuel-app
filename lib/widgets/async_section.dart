import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'failure_view.dart';

/// The shared way a screen shows one piece of API data: a spinner while it
/// first loads, a failure with Retry (including "no connection", ADR-0001),
/// then [builder]. While it reloads, the last data stays with a thin
/// progress bar above it.
class AsyncSection<T> extends ConsumerWidget {
  const AsyncSection({
    super.key,
    required this.provider,
    required this.builder,
  });

  final FutureProvider<T> provider;
  final Widget Function(BuildContext context, T value) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(provider);
    if (value.hasError && !value.isLoading) {
      return FailureView(
        error: value.error!,
        onRetry: () => ref.invalidate(provider),
      );
    }
    if (value.hasValue) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (value.isLoading) const LinearProgressIndicator(minHeight: 2),
          builder(context, value.requireValue),
        ],
      );
    }
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

/// Pull-to-refresh for a screen: reloads every one of [providers] and
/// settles when all have answered. Failures show in their [AsyncSection]s.
class PullToRefresh extends ConsumerWidget {
  const PullToRefresh({
    super.key,
    required this.providers,
    required this.child,
  });

  final List<FutureProvider<Object?>> providers;

  /// A scrollable; give it [AlwaysScrollableScrollPhysics] so a short screen
  /// can still be pulled.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () => Future.wait([
        for (final provider in providers)
          ref.refresh(provider.future).then<void>((_) {}, onError: (_) {}),
      ]),
      child: child,
    );
  }
}
