import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/users/user.dart';
import 'session.dart';

/// The signed-in role, watched. Fails closed: a manager's view until the
/// session says otherwise, so nothing owner-only shows by mistake. Screens
/// read the role through this, then ask [RoleRules].
Role signedInRole(WidgetRef ref) =>
    ref.watch(sessionProvider).value?.role ?? Role.manager;

/// The one place that answers "can this role see X". Screens ask these,
/// never whether a field happened to be in a response.
extension RoleRules on Role {
  /// Company (view and rename) is the owner's alone.
  bool get canManageCompany => this == Role.owner;

  /// The roles this person sees in Users and may give a new user: managers
  /// and employees for an owner, employees only for a manager.
  List<UserRole> get manageableRoles => switch (this) {
    Role.owner => const [UserRole.employee, UserRole.manager],
    Role.manager => const [UserRole.employee],
  };

  /// Gross Profit, Net Profit, Cost of Fuel Sold and Current Cost are the
  /// owner's alone.
  bool get canSeeProfit => this == Role.owner;

  /// A manager's expenses never include Company-level Expenses, so they are
  /// station expenses only.
  bool get seesCompanyLevelExpenses => this == Role.owner;

  /// Only an owner records a Company-level Expense, so only an owner's
  /// expense form offers "Company-level (no station)".
  bool get canRecordCompanyLevelExpenses => this == Role.owner;

  /// Adding and deleting stations is the owner's alone. Editing one is
  /// open to managers too.
  bool get canManageStations => this == Role.owner;

  /// Adding, editing and deleting fuel tanks is the owner's alone.
  bool get canManageFuelTanks => this == Role.owner;

  /// Fuel Transfer is the owner's alone.
  bool get canTransferFuel => this == Role.owner;

  /// A manager runs only the stations in their Station Access, so Profile
  /// lists them. An owner reaches every station and has none.
  bool get hasStationAccess => this == Role.manager;
}
