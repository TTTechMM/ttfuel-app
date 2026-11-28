import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../api/api_enum.dart';
import '../../api/paged_list.dart';

/// The roles an owner or manager can manage through Users. Owners never
/// appear here, not even the signed-in one.
enum UserRole { manager, employee }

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
      role: UserRole.values.fromApi(map['role']),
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

/// `GET /users` for a search, a page at a time. The API already limits the
/// list to the roles the signed-in person manages.
class UsersListController extends PagedListController<ManagedUser> {
  UsersListController(this.search);

  final String search;

  @override
  String get path => '/users';

  @override
  ManagedUser decodeItem(Object? json) => ManagedUser.fromJson(json);

  @override
  Map<String, Object?> watchQuery() => {
    if (search.isNotEmpty) 'search': search,
  };
}

final usersListProvider = AsyncNotifierProvider.autoDispose
    .family<UsersListController, PagedList<ManagedUser>, String>(
      UsersListController.new,
    );
