import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../widgets/failure_view.dart';
import 'user.dart';
import 'user_form_screen.dart';
import 'users_screen.dart';

/// One user, with the ways to change or remove them.
class UserDetailScreen extends ConsumerWidget {
  const UserDetailScreen({super.key, required this.id});

  final int id;

  /// The route's path under Users.
  static const path = ':id';

  /// Where user [id] lives.
  static String location(int id) => '/more/${UsersScreen.path}/$id';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final user = ref.watch(userProvider(id));
    return Scaffold(
      appBar: AppBar(
        title: Text(user.value?.name ?? ''),
        actions: [
          if (user.hasValue)
            IconButton(
              tooltip: l10n.edit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  context.go('${location(id)}/${EditUserScreen.path}'),
            ),
        ],
      ),
      body: switch (user) {
        AsyncValue(:final error?, isLoading: false) => UserLoadFailure(
          id: id,
          error: error,
        ),
        AsyncValue(:final value?) => RefreshIndicator(
          onRefresh: () => ref.refresh(userProvider(id).future),
          child: _UserDetails(key: ObjectKey(value), user: value),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// Why user [id] couldn't be loaded: gone or out of scope, or a failure
/// worth retrying.
class UserLoadFailure extends ConsumerWidget {
  const UserLoadFailure({super.key, required this.id, required this.error});

  final int id;
  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (error is NotFound) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(context.l10n.userNotFound, textAlign: TextAlign.center),
        ),
      );
    }
    return FailureView(
      error: error,
      onRetry: () => ref.invalidate(userProvider(id)),
    );
  }
}

class _UserDetails extends ConsumerStatefulWidget {
  const _UserDetails({super.key, required this.user});

  final ManagedUser user;

  @override
  ConsumerState<_UserDetails> createState() => _UserDetailsState();
}

class _UserDetailsState extends ConsumerState<_UserDetails> {
  late var _user = widget.user;
  bool _busy = false;

  /// Runs [action], reporting a failure. A `404` means the user is gone or
  /// out of scope, so the screen reloads to say so.
  Future<void> _run(Future<void> Function() action) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
    } on NotFound {
      messenger.showSnackBar(SnackBar(content: Text(l10n.userNotFound)));
      ref.invalidate(userProvider(_user.id));
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(content: Text(failureMessage(l10n, failure))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleStatus() => _run(() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final saved = await ref.read(apiClientProvider).patch(
      '/users/${_user.id}',
      {'status': _user.status.toggled.name},
      decode: ManagedUser.fromJson,
    );
    ref.invalidate(usersListProvider);
    if (mounted) setState(() => _user = saved);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          saved.isActive
              ? l10n.madeActive(saved.name)
              : l10n.madeInactive(saved.name),
        ),
      ),
    );
  });

  /// Soft-deletes the user after confirming; their past transactions stay.
  Future<void> _delete() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.deleteUserConfirm(_user.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    await _run(() async {
      await ref.read(apiClientProvider).delete('/users/${_user.id}');
      ref.invalidate(usersListProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.userDeleted)));
      router.go('/more/${UsersScreen.path}');
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = _user;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        ListTile(
          title: Text(l10n.role),
          subtitle: Text(l10n.userRoleLabel(user.role)),
        ),
        if (user.role == UserRole.employee)
          ListTile(
            title: Text(l10n.station),
            subtitle: Text(user.station?.name ?? l10n.noStation),
          ),
        if (user.role == UserRole.manager)
          ListTile(
            title: Text(l10n.stations),
            subtitle: Text(
              user.stations.isEmpty
                  ? l10n.noStations
                  : user.stations.map((s) => s.name).join('\n'),
            ),
          ),
        ListTile(
          title: Text(l10n.status),
          subtitle: Text(l10n.userStatusLabel(user.status)),
        ),
        if (user.phone case final phone?)
          ListTile(title: Text(l10n.phone), subtitle: Text(phone)),
        if (user.email case final email?)
          ListTile(title: Text(l10n.email), subtitle: Text(email)),
        if (user.address case final address?)
          ListTile(title: Text(l10n.address), subtitle: Text(address)),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: OutlinedButton(
            onPressed: _busy ? null : _toggleStatus,
            child: Text(user.isActive ? l10n.makeInactive : l10n.makeActive),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: _busy ? null : _delete,
            child: Text(l10n.deleteUser),
          ),
        ),
      ],
    );
  }
}
