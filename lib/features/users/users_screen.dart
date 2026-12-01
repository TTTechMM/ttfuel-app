import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/paged_list.dart';
import '../../l10n/l10n.dart';
import '../options/options_data.dart';
import '../../widgets/failure_view.dart';
import 'user.dart';
import 'user_detail_screen.dart';
import 'user_form_screen.dart';

/// The people the signed-in role manages, with search and infinite scroll.
class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  /// The route's path under the More tab.
  static const path = 'users';

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  /// How long typing pauses before the list is searched.
  static const _searchDelay = Duration(milliseconds: 400);

  String _search = '';
  int? _stationId;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _searchChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(_searchDelay, () {
      if (mounted) setState(() => _search = text.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = usersListProvider((
      search: _search,
      stationId: _stationId,
    ));
    final list = ref.watch(provider);
    final stations = ref.watch(stationOptionsProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.users)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            context.go('/more/${UsersScreen.path}/${CreateUserScreen.path}'),
        icon: const Icon(Icons.person_add_outlined),
        label: Text(l10n.addUser),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: _searchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.searchUsers,
              ),
            ),
          ),
          // A choice between fewer than two stations changes nothing.
          if (stations.length >= 2)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: DropdownButtonFormField<int?>(
                isExpanded: true,
                initialValue: _stationId,
                decoration: InputDecoration(
                  labelText: l10n.station,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem(child: Text(l10n.allStations)),
                  for (final station in stations)
                    DropdownMenuItem(
                      value: station.id,
                      child: Text(station.name),
                    ),
                ],
                onChanged: (id) => setState(() => _stationId = id),
              ),
            ),
          Expanded(
            child: switch (list) {
              AsyncValue(:final error?, isLoading: false) => FailureView(
                error: error,
                onRetry: () => ref.invalidate(provider),
              ),
              AsyncValue(:final value?) => RefreshIndicator(
                onRefresh: () => ref.refresh(provider.future),
                child: _UserList(
                  list: value,
                  onLoadMore: () => ref.read(provider.notifier).loadMore(),
                ),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

class _UserList extends StatelessWidget {
  const _UserList({required this.list, required this.onLoadMore});

  final PagedList<ManagedUser> list;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final users = list.items;
    if (users.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: Text(l10n.noUsers)),
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: users.length + (list.hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < users.length) return _UserTile(user: users[index]);
        final failure = list.loadMoreFailure;
        if (failure != null) {
          return ListTile(
            title: Text(failureMessage(l10n, failure)),
            trailing: TextButton(
              onPressed: onLoadMore,
              child: Text(l10n.retry),
            ),
          );
        }
        // The end of the list came into view: fetch the next page.
        if (!list.loadingMore) {
          WidgetsBinding.instance.addPostFrameCallback((_) => onLoadMore());
        }
        return const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user});

  final ManagedUser user;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final contact = user.phone ?? user.email;
    return ListTile(
      onTap: () => context.go(UserDetailScreen.location(user.id)),
      title: Text(user.name),
      subtitle: Text(
        [
          l10n.userRoleLabel(user.role),
          if (user.role == UserRole.employee)
            user.station?.name ?? l10n.noStation,
          if (user.role == UserRole.manager)
            user.stationNames ?? l10n.noStations,
          ?contact,
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        l10n.userStatusLabel(user.status),
        style: theme.textTheme.labelMedium?.copyWith(
          color: user.isActive
              ? theme.colorScheme.primary
              : theme.colorScheme.outline,
        ),
      ),
    );
  }
}
