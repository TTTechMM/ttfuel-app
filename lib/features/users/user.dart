import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../api/api_enum.dart';
import '../../api/paged_list.dart';
import '../options/options_data.dart';
import '../stations/stations_data.dart';

/// The roles an owner or manager can manage through Users. Owners never
/// appear here, not even the signed-in one.
enum UserRole { manager, employee }

/// Whether a user is in service (see GLOSSARY.md).
enum UserStatus {
  active,
  inactive;

  /// The status a Make active / Make inactive switches to.
  UserStatus get toggled => this == active ? inactive : active;
}

/// One person in `GET /users`.
class ManagedUser {
  const ManagedUser({
    required this.id,
    required this.name,
    required this.role,
    required this.status,
    this.email,
    this.phone,
    this.address,
    this.station,
    this.stations = const [],
  });

  factory ManagedUser.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return ManagedUser(
      id: map['id'] as int,
      name: map['name'] as String,
      role: UserRole.values.fromApi(map['role']),
      status: UserStatus.values.fromApi(map['status']),
      email: map['email'] as String?,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      station: switch (map['station']) {
        null => null,
        final station => PickerOption.fromJson(station),
      },
      stations: [
        for (final station in (map['stations'] as List<Object?>?) ?? const [])
          PickerOption.fromJson(station),
      ],
    );
  }

  final int id;
  final String name;
  final UserRole role;

  final UserStatus status;
  final String? email;
  final String? phone;
  final String? address;

  /// The station an employee belongs to. Null for a manager, and for a
  /// legacy employee record that has none.
  final PickerOption? station;

  /// The stations a manager runs (Station Access). Empty for an employee,
  /// and for a manager whose stations were all deleted.
  final List<PickerOption> stations;

  /// Where this user works: an employee's one station, or the stations a
  /// manager runs. Empty when there are none.
  List<String> get stationNames => switch (role) {
    UserRole.employee => [?station?.name],
    UserRole.manager => [for (final station in stations) station.name],
  };

  bool get isActive => status == UserStatus.active;
}

/// `GET /users/:id`, loaded fresh each time the user is opened (ADR-0001).
/// A `404` means the user is gone or out of this person's scope.
final userProvider = FutureProvider.autoDispose.family<ManagedUser, int>(
  (ref, id) => ref
      .read(apiClientProvider)
      .get('/users/$id', decode: ManagedUser.fromJson),
);

/// What the users list asks for: the search text, and the one station to
/// narrow it to (null for every station).
typedef UsersQuery = ({String search, int? stationId});

/// `GET /users` for a [UsersQuery], a page at a time. The API already limits
/// the list to the roles and stations the signed-in person manages.
class UsersListController extends PagedListController<ManagedUser> {
  UsersListController(this.query);

  final UsersQuery query;

  @override
  String get path => '/users';

  @override
  ManagedUser decodeItem(Object? json) => ManagedUser.fromJson(json);

  @override
  Map<String, Object?> watchQuery() => {
    if (query.search.isNotEmpty) 'search': query.search,
    'stationId': ?query.stationId,
  };
}

final usersListProvider = AsyncNotifierProvider.autoDispose
    .family<UsersListController, PagedList<ManagedUser>, UsersQuery>(
      UsersListController.new,
    );

/// After a user is added, edited, made (in)active or deleted: reload the
/// users list, and every station's detail, whose Managers section lists
/// whoever now runs it (story 30).
void usersChanged(WidgetRef ref) => ref
  ..invalidate(usersListProvider)
  ..invalidate(stationDetailProvider);
