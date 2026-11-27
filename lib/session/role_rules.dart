import 'session.dart';

/// The one place that answers "can this role see X". Screens ask these,
/// never whether a field happened to be in a response.
extension RoleRules on Role {
  /// Company (view and rename) is the owner's alone.
  bool get canManageCompany => this == Role.owner;
}
