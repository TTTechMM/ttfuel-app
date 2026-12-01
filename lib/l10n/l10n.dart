import 'package:flutter/widgets.dart';

import '../features/users/user.dart';
import '../fuel_type.dart';
import '../session/session.dart';
import '../transaction_type.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

extension L10nOfContext on BuildContext {
  /// The UI strings in the current app language.
  L10n get l10n => L10n.of(this);
}

/// How domain values (defined without any UI strings) are named on screen.
extension DomainLabels on L10n {
  String roleLabel(Role role) => switch (role) {
    Role.owner => roleOwner,
    Role.manager => roleManager,
  };

  String userRoleLabel(UserRole role) => switch (role) {
    UserRole.manager => roleManager,
    UserRole.employee => roleEmployee,
  };

  /// What [ManagedUser.stationNames] is called: "Station" for an employee,
  /// "Stations" for a manager.
  String userStationsTitle(UserRole role) => switch (role) {
    UserRole.employee => station,
    UserRole.manager => stations,
  };

  /// [user]'s stations joined by [separator], or "No station(s)" when they
  /// have none.
  String userStationsLabel(ManagedUser user, {String separator = ', '}) =>
      switch (user.stationNames) {
        [] => switch (user.role) {
          UserRole.employee => noStation,
          UserRole.manager => noStations,
        },
        final names => names.join(separator),
      };

  String userStatusLabel(UserStatus status) => switch (status) {
    UserStatus.active => statusActive,
    UserStatus.inactive => statusInactive,
  };

  String fuelTypeLabel(FuelType type) => switch (type) {
    FuelType.octane92 => fuelTypeOctane92,
    FuelType.octane95 => fuelTypeOctane95,
    FuelType.diesel => fuelTypeDiesel,
    FuelType.premium => fuelTypePremium,
  };

  String transactionTypeLabel(TransactionType type) => switch (type) {
    TransactionType.buy => transactionTypeBuy,
    TransactionType.sell => transactionTypeSell,
    TransactionType.expense => transactionTypeExpense,
  };
}
