import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';

/// The roles an owner or manager can manage through Users. Owners never
/// appear here, not even the signed-in one.
enum UserRole {
  manager,
  employee;

  static UserRole fromApi(Object? value) => values.firstWhere(
    (r) => r.name == value,
    orElse: () => throw TypeError(),
  );
}

/// One person in `GET /users`.
class ManagedUser {
  const ManagedUser({
    required this.id,
    required this.name,
    required this.role,
    required this.active,
    this.email,
    this.phone,
    this.address,
  });

  factory ManagedUser.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return ManagedUser(
      id: map['id'] as int,
      name: map['name'] as String,
      role: UserRole.fromApi(map['role']),
      active: map['status'] == 'active',
      email: map['email'] as String?,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
    );
  }

  final int id;
  final String name;
  final UserRole role;

  /// Active or Inactive (see GLOSSARY.md).
  final bool active;
  final String? email;
  final String? phone;
  final String? address;

  /// The `PATCH /users/:id` status value for [active].
  static String statusFor({required bool active}) =>
      active ? 'active' : 'inactive';
}

/// `GET /users/:id`, loaded fresh each time the user is opened (ADR-0001).
/// A `404` means the user is gone or out of this person's scope.
final userProvider = FutureProvider.autoDispose.family<ManagedUser, int>(
  (ref, id) => ref
      .read(apiClientProvider)
      .get('/users/$id', decode: ManagedUser.fromJson),
);

/// The users loaded so far for one search, and the page to load next.
class UsersList {
  const UsersList({
    required this.users,
    this.nextPage,
    this.loadingMore = false,
    this.loadMoreFailure,
  });

  final List<ManagedUser> users;
  final int? nextPage;
  final bool loadingMore;

  /// Why the last [UsersListController.loadMore] failed, if it did.
  final Object? loadMoreFailure;

  bool get hasMore => nextPage != null;
}

/// `GET /users` for a search, in pages of [pageSize], loaded fresh each time
/// the list opens (ADR-0001). The API already limits the list to the roles
/// the signed-in person manages.
class UsersListController extends AsyncNotifier<UsersList> {
  UsersListController(this.search);

  final String search;

  static const pageSize = 20;

  @override
  Future<UsersList> build() async {
    final page = await _fetch(1);
    return UsersList(users: page.items, nextPage: page.nextPage);
  }

  /// Appends the next page, unless one is loading or there is none.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(
      UsersList(
        users: current.users,
        nextPage: current.nextPage,
        loadingMore: true,
      ),
    );
    try {
      final page = await _fetch(current.nextPage!);
      state = AsyncData(
        UsersList(
          users: [...current.users, ...page.items],
          nextPage: page.nextPage,
        ),
      );
    } on Object catch (failure) {
      state = AsyncData(
        UsersList(
          users: current.users,
          nextPage: current.nextPage,
          loadMoreFailure: failure,
        ),
      );
    }
  }

  Future<ApiPage<ManagedUser>> _fetch(int page) => ref
      .read(apiClientProvider)
      .getPage(
        '/users',
        query: {
          'page': page,
          'size': pageSize,
          if (search.isNotEmpty) 'search': search,
        },
        decodeItem: ManagedUser.fromJson,
      );
}

final usersListProvider = AsyncNotifierProvider.autoDispose
    .family<UsersListController, UsersList, String>(UsersListController.new);
