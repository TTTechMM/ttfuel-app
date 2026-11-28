import 'package:decimal/decimal.dart';

import '../../formatting.dart';
import '../../transaction_type.dart';

/// Why the app won't send a field yet. The server checks the rest.
enum FieldProblem { required, belowMinimum, inFuture }

/// What's being entered on a new transaction, and the rules for its type:
/// which fields it needs, their defaults, and the auto-filled total amount.
///
/// Field names are the API's, so the app's problems and the server's field
/// errors land under the same inputs.
class TransactionForm {
  /// A new buy, happening [now] (to the minute) unless told otherwise.
  TransactionForm.buy({required DateTime now})
    : type = TransactionType.buy,
      transactedAt = _toMinute(now);

  /// A new form of [type]; only for types [canRecord] allows.
  factory TransactionForm.start(
    TransactionType type, {
    required DateTime now,
  }) => switch (type) {
    TransactionType.buy => TransactionForm.buy(now: now),
    _ => throw UnsupportedError('Recording a ${type.name} is not built yet'),
  };

  /// Whether the app can record a transaction of [type] yet.
  static bool canRecord(TransactionType type) => type == TransactionType.buy;

  final TransactionType type;

  int? _stationId;
  int? get stationId => _stationId;

  /// Choosing another station clears the fuel tank, which belongs to one.
  set stationId(int? id) {
    if (id != _stationId) fuelTankId = null;
    _stationId = id;
  }

  int? fuelTankId;

  /// When the transaction happened, as an instant.
  DateTime transactedAt;

  String? note;

  String _literPrice = '';
  String _totalLiter = '';
  String _totalAmount = '';
  bool _amountEdited = false;

  /// Always starts empty: there is no remembered price.
  String get literPrice => _literPrice;
  set literPrice(String value) {
    _literPrice = value;
    _follow();
  }

  String get totalLiter => _totalLiter;
  set totalLiter(String value) {
    _totalLiter = value;
    _follow();
  }

  /// Filled in as liter price × total liters, rounded to 2 places, until
  /// it is set directly; from then on it keeps what was set.
  String get totalAmount => _totalAmount;
  set totalAmount(String value) {
    _totalAmount = value;
    _amountEdited = true;
  }

  void _follow() {
    if (_amountEdited) return;
    final price = Decimal.tryParse(_literPrice);
    final liters = Decimal.tryParse(_totalLiter);
    _totalAmount = price == null || liters == null
        ? ''
        : (price * liters).round(scale: 2).toString();
  }

  /// What stops this being sent, by API field name, judged at [now].
  Map<String, FieldProblem> errors({required DateTime now}) => {
    if (_stationId == null) 'stationId': FieldProblem.required,
    if (fuelTankId == null) 'fuelTankId': FieldProblem.required,
    if (transactedAt.isAfter(now)) 'transactedAt': FieldProblem.inFuture,
    ..._amount('literPrice', _literPrice),
    ..._amount('totalLiter', _totalLiter),
    ..._amount('totalAmount', _totalAmount),
  };

  /// The body of `POST /transactions`.
  Map<String, Object?> toApi() => {
    'transactionType': type.name,
    'stationId': _stationId,
    'fuelTankId': fuelTankId,
    'transactedAt': apiDateTime(transactedAt),
    'literPrice': _literPrice,
    'totalLiter': _totalLiter,
    'totalAmount': _totalAmount,
    'note': (note?.trim().isEmpty ?? true) ? null : note,
  };
}

final _minimum = Decimal.parse('0.01');

Map<String, FieldProblem> _amount(String field, String value) {
  if (value.trim().isEmpty) return {field: FieldProblem.required};
  final amount = Decimal.tryParse(value);
  if (amount == null || amount < _minimum) {
    return {field: FieldProblem.belowMinimum};
  }
  return const {};
}

DateTime _toMinute(DateTime t) {
  final utc = t.toUtc();
  return DateTime.utc(utc.year, utc.month, utc.day, utc.hour, utc.minute);
}
