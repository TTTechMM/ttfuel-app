import 'package:decimal/decimal.dart';

import '../../formatting.dart';
import '../../transaction_type.dart';

/// Why the app won't send a field yet. The server checks the rest.
enum FieldProblem { required, belowMinimum, inFuture, beforeStart }

/// What's being entered on a new transaction, and the rules for its type:
/// which fields it needs, their defaults, and the auto-filled total amount.
///
/// Field names are the API's, so the app's problems and the server's field
/// errors land under the same inputs.
class TransactionForm {
  /// A new buy, happening [now] (to the minute) unless told otherwise.
  TransactionForm.buy({required DateTime now})
    : type = TransactionType.buy,
      transactedAt = _toMinute(now),
      companyLevelAllowed = false;

  /// A new expense, happening [now] (to the minute) unless told otherwise.
  /// With [companyLevelAllowed] (an owner, by the role rules) it starts as a
  /// Company-level Expense, with no station; otherwise it needs a station.
  TransactionForm.expense({
    required DateTime now,
    required this.companyLevelAllowed,
  }) : type = TransactionType.expense,
       transactedAt = _toMinute(now);

  /// A new sell, starting [now] (to the minute) and ending when it starts,
  /// unless told otherwise.
  TransactionForm.sell({required DateTime now})
    : type = TransactionType.sell,
      transactedAt = _toMinute(now),
      startedAt = _toMinute(now),
      companyLevelAllowed = false;

  /// A new form of [type]; only for types [canRecord] allows.
  factory TransactionForm.start(
    TransactionType type, {
    required DateTime now,
    bool companyLevelAllowed = false,
  }) => switch (type) {
    TransactionType.buy => TransactionForm.buy(now: now),
    TransactionType.sell => TransactionForm.sell(now: now),
    TransactionType.expense => TransactionForm.expense(
      now: now,
      companyLevelAllowed: companyLevelAllowed,
    ),
  };

  /// Whether the app can record a transaction of [type] yet.
  static bool canRecord(TransactionType type) =>
      type == TransactionType.buy ||
      type == TransactionType.sell ||
      type == TransactionType.expense;

  final TransactionType type;

  /// Whether an expense may go without a station, as a Company-level
  /// Expense. Only ever true for an expense.
  final bool companyLevelAllowed;

  int? _stationId;
  int? get stationId => _stationId;

  /// Choosing another station clears the fuel tank and fuel pump, which
  /// belong to one.
  set stationId(int? id) {
    if (id != _stationId) {
      fuelTankId = null;
      fuelPumpId = null;
    }
    _stationId = id;
  }

  int? fuelTankId;

  /// When the transaction happened, as an instant.
  DateTime transactedAt;

  String? note;

  // Sell only.

  /// The pump the fuel was sold from; the server takes its tank.
  int? fuelPumpId;

  /// The employee who sold it.
  int? userId;

  /// When a sell's shift started.
  DateTime? startedAt;

  DateTime? _endedAt;

  /// When a sell's shift ended: the start, until set directly.
  DateTime? get endedAt => _endedAt ?? startedAt;
  set endedAt(DateTime? value) => _endedAt = value;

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
  Map<String, FieldProblem> errors({required DateTime now}) => switch (type) {
    TransactionType.expense => {
      if (_stationId == null && !companyLevelAllowed)
        'stationId': FieldProblem.required,
      if (transactedAt.isAfter(now)) 'transactedAt': FieldProblem.inFuture,
      ..._amount('totalAmount', _totalAmount),
    },
    _ => _fuelErrors(now),
  };

  Map<String, FieldProblem> _fuelErrors(DateTime now) => {
    if (_stationId == null) 'stationId': FieldProblem.required,
    if (type == TransactionType.buy) ...{
      if (fuelTankId == null) 'fuelTankId': FieldProblem.required,
      if (transactedAt.isAfter(now)) 'transactedAt': FieldProblem.inFuture,
    },
    if (type == TransactionType.sell) ..._sellErrors(now),
    ..._amount('literPrice', _literPrice),
    ..._amount('totalLiter', _totalLiter),
    ..._amount('totalAmount', _totalAmount),
  };

  Map<String, FieldProblem> _sellErrors(DateTime now) {
    final start = startedAt, end = endedAt;
    return {
      if (fuelPumpId == null) 'fuelPumpId': FieldProblem.required,
      if (userId == null) 'userId': FieldProblem.required,
      if (start == null)
        'startedAt': FieldProblem.required
      else if (start.isAfter(now))
        'startedAt': FieldProblem.inFuture,
      if (end == null)
        'endedAt': FieldProblem.required
      else if (end.isAfter(now))
        'endedAt': FieldProblem.inFuture
      else if (start != null && end.isBefore(start))
        'endedAt': FieldProblem.beforeStart,
    };
  }

  /// The body of `POST /transactions`.
  Map<String, Object?> toApi() => switch (type) {
    // A Company-level Expense sends no stationId at all.
    TransactionType.expense => {
      'transactionType': type.name,
      if (_stationId != null) 'stationId': _stationId,
      'transactedAt': apiDateTime(transactedAt),
      'totalAmount': _totalAmount,
      'note': _note,
    },
    _ => _fuelApi(),
  };

  Map<String, Object?> _fuelApi() => {
    'transactionType': type.name,
    'stationId': _stationId,
    if (type == TransactionType.buy) ...{
      'fuelTankId': fuelTankId,
      'transactedAt': apiDateTime(transactedAt),
    },
    if (type == TransactionType.sell) ...{
      'fuelPumpId': fuelPumpId,
      'userId': userId,
      'startedAt': _apiDateTimeOrNull(startedAt),
      'endedAt': _apiDateTimeOrNull(endedAt),
    },
    'literPrice': _literPrice,
    'totalLiter': _totalLiter,
    'totalAmount': _totalAmount,
    'note': _note,
  };

  String? get _note => (note?.trim().isEmpty ?? true) ? null : note;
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

String? _apiDateTimeOrNull(DateTime? t) => t == null ? null : apiDateTime(t);

DateTime _toMinute(DateTime t) {
  final utc = t.toUtc();
  return DateTime.utc(utc.year, utc.month, utc.day, utc.hour, utc.minute);
}
