import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/paged_list.dart';
import '../../l10n/l10n.dart';
import '../../widgets/failure_view.dart';
import 'station_actions.dart';
import 'station_edit_screen.dart';
import 'stations_data.dart';

/// The Stations tab: the company's stations, searchable by name, loading
/// more as the list scrolls.
class StationListScreen extends ConsumerStatefulWidget {
  const StationListScreen({super.key});

  @override
  ConsumerState<StationListScreen> createState() => _StationListScreenState();
}

class _StationListScreenState extends ConsumerState<StationListScreen> {
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  /// Searches once typing pauses, not on every key.
  void _searchChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => ref.read(stationSearchProvider.notifier).set(text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final list = ref.watch(stationListProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabStations),
        actions: [
          if (canManageStations(ref))
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: l10n.addStation,
              onPressed: () =>
                  context.go('/stations/${StationEditScreen.addPath}'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SearchBar(
              hintText: l10n.searchStations,
              leading: const Icon(Icons.search),
              onChanged: _searchChanged,
            ),
          ),
          if (list.isLoading && list.hasValue)
            const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: switch (list) {
              AsyncValue(:final error?, isLoading: false) => FailureView(
                error: error,
                onRetry: () => ref.invalidate(stationListProvider),
              ),
              AsyncValue(:final value?) => RefreshIndicator(
                onRefresh: () => ref
                    .refresh(stationListProvider.future)
                    .then<void>((_) {}, onError: (_) {}),
                child: _Rows(value),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

class _Rows extends ConsumerWidget {
  const _Rows(this.list);

  final PagedList<StationRow> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final rows = list.items;
    if (rows.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: Text(l10n.noStations)),
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: rows.length + (list.hasMore ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == rows.length) {
          final controller = ref.read(stationListProvider.notifier);
          if (list.loadMoreFailure != null) {
            return Center(
              child: TextButton(
                onPressed: controller.loadMore,
                child: Text(l10n.retry),
              ),
            );
          }
          // The end of what's loaded is on screen: fetch the next page.
          Future.microtask(controller.loadMore);
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final station = rows[i];
        return ListTile(
          leading: const Icon(Icons.local_gas_station_outlined),
          title: Text(station.name),
          subtitle: Text(
            l10n.stationEquipment(station.tankCount, station.pumpCount),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/stations/${station.id}'),
        );
      },
    );
  }
}
