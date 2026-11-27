/// What a transaction records: fuel bought into a tank, fuel sold from a
/// pump, or money spent.
enum TransactionType {
  buy,
  sell,
  expense;

  static TransactionType fromApi(Object? value) => values.firstWhere(
    (t) => t.name == value,
    orElse: () => throw TypeError(),
  );
}
