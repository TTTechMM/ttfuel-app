/// The grade of fuel a fuel tank holds.
enum FuelType {
  octane92,
  octane95,
  diesel,
  premium;

  static FuelType fromApi(Object? value) => values.firstWhere(
    (t) => t.name == value,
    orElse: () => throw TypeError(),
  );
}
