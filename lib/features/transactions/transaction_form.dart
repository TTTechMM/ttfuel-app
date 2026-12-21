import 'package:decimal/decimal.dart';

import '../../formatting.dart';
import '../../transaction_type.dart';

/// Why the app won't send a field yet. The server checks the rest.
enum FieldProblem { required, belowMinimum, inFuture, beforeStart }

/// What's being entered on a new transaction, and the rules for its type:
/// which fields it needs, their defaults, and what is sent. One subclass per
/// transaction type: [BuyForm], [SellForm] and [ExpenseForm].
///
/// Field names are the API's, so the app's problems and the server's field
/// errors land under the same inputs.
sealed class TransactionForm {
  TransactionForm._();

  /// A new form of [type], happening [now] (to the minute) unless told
  /// otherwise. [companyLevelAllowed] is for an expense only.
  factory TransactionForm.start(
    TransactionType type, {
    required DateTime now,
    bool companyLevelAllowed = false,
  }) => switch (type) {
    TransactionType.buy => BuyForm(now: now),
    TransactionType.sell => SellForm(now: now),
    TransactionType.expense => ExpenseForm(
      now: now,
      companyLevelAllowed: companyLevelAllowed,
    ),
  };

  TransactionType get type;

  int? _stationId;
  int? get stationId => _stationId;

  /// Choosing another station clears what belongs to the old one.
  set stationId(int? id) {
    if (id != _stationId) _stationChanged();
    _stationId = id;
  }

  void _stationChanged() {}

  String? note;

  String get totalAmount;
  set totalAmount(String value);

  /// What stops this being sent, by API field name, judged at [now].
  Map<String, FieldProblem> errors({required DateTime now});

  /// The body of `POST /transactions`.
  Map<String, Object?> toApi();

  String? get _note => (note?.trim().isEmpty ?? true) ? null : note;
}

/// A buy or a sell: fuel by the liter, with a total amount that fills itself
/// in.
sealed class FuelForm extends TransactionForm {
  FuelForm._() : super._();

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

  /// Filled in as total liters × what each liter costs ([_perLiter]: the
  /// liter price, plus a buy's transport charge), rounded to 2 places, until
  /// it is set directly; from then on it keeps what was set.
  @override
  String get totalAmount => _totalAmount;
  @override
  set totalAmount(String value) {
    _totalAmount = value;
    _amountEdited = true;
  }

  /// What each liter adds to the total amount, beyond its liter price.
  Decimal get _extraPerLiter => Decimal.zero;

  /// The liter price plus [_extraPerLiter], or null while it isn't a number.
  Decimal? get _perLiter {
    final price = Decimal.tryParse(_literPrice);
    return price == null ? null : price + _extraPerLiter;
  }

  void _follow() {
    if (_amountEdited) return;
    final perLiter = _perLiter;
    final liters = Decimal.tryParse(_totalLiter);
    _totalAmount = perLiter == null || liters == null
        ? ''
        : (perLiter * liters).round(scale: 2).toString();
  }

  Map<String, FieldProblem> get _fuelErrors => {
    if (_stationId == null) 'stationId': FieldProblem.required,
    ..._amount('literPrice', _literPrice),
    ..._amount('totalLiter', _totalLiter),
    ..._amount('totalAmount', _totalAmount),
  };

  Map<String, Object?> get _fuelApi => {
    'transactionType': type.name,
    'stationId': _stationId,
    'literPrice': _literPrice,
    'totalLiter': _totalLiter,
    'totalAmount': _totalAmount,
    'note': _note,
  };
}

/// A new buy: fuel into one fuel tank.
class BuyForm extends FuelForm {
  /// Happening [now] (to the minute) unless told otherwise.
  BuyForm({required DateTime now}) : transactedAt = _toMinute(now), super._();

  @override
  TransactionType get type => TransactionType.buy;

  int? fuelTankId;

  String _transportCharge = '';

  /// MMK per liter to bring the fuel to the station. Optional: left blank,
  /// none is sent and the server stores 0. Counted in the total amount it
  /// fills in.
  String get transportCharge => _transportCharge;
  set transportCharge(String value) {
    _transportCharge = value;
    _follow();
  }

  Decimal? get _transportChargeOrNull => Decimal.tryParse(_transportCharge);

  @override
  Decimal get _extraPerLiter => _transportChargeOrNull ?? Decimal.zero;

  /// When the buy happened, as an instant.
  DateTime transactedAt;

  @override
  void _stationChanged() => fuelTankId = null;

  @override
  Map<String, FieldProblem> errors({required DateTime now}) => {
    ..._fuelErrors,
    if (fuelTankId == null) 'fuelTankId': FieldProblem.required,
    if (transactedAt.isAfter(now)) 'transactedAt': FieldProblem.inFuture,
  };

  @override
  Map<String, Object?> toApi() => {
    ..._fuelApi,
    if (_transportChargeOrNull != null) 'transportCharge': _transportCharge,
    'fuelTankId': fuelTankId,
    'transactedAt': apiDateTime(transactedAt),
  };
}

/// A new sell: fuel an employee sold from one fuel pump between a start and
/// an end.
class SellForm extends FuelForm {
  /// Starting [now] (to the minute) and ending when it starts, unless told
  /// otherwise.
  SellForm({required DateTime now}) : startedAt = _toMinute(now), super._();

  @override
  TransactionType get type => TransactionType.sell;

  /// The pump the fuel was sold from; the server takes its tank.
  int? fuelPumpId;

  /// The employee who sold it, or none: then it is credited to no one.
  int? userId;

  /// When the sell started.
  DateTime startedAt;

  DateTime? _endedAt;

  /// When the sell ended: the start, until set directly.
  DateTime get endedAt => _endedAt ?? startedAt;
  set endedAt(DateTime value) => _endedAt = value;

  /// The pump and the employee both belong to the old station.
  @override
  void _stationChanged() {
    fuelPumpId = null;
    userId = null;
  }

  @override
  Map<String, FieldProblem> errors({required DateTime now}) => {
    ..._fuelErrors,
    if (fuelPumpId == null) 'fuelPumpId': FieldProblem.required,
    if (startedAt.isAfter(now)) 'startedAt': FieldProblem.inFuture,
    if (endedAt.isAfter(now))
      'endedAt': FieldProblem.inFuture
    else if (endedAt.isBefore(startedAt))
      'endedAt': FieldProblem.beforeStart,
  };

  @override
  Map<String, Object?> toApi() => {
    ..._fuelApi,
    'fuelPumpId': fuelPumpId,
    'userId': userId,
    'startedAt': apiDateTime(startedAt),
    'endedAt': apiDateTime(endedAt),
  };
}

/// A new expense: money spent at a station, or for the company as a whole.
class ExpenseForm extends TransactionForm {
  /// Happening [now] (to the minute) unless told otherwise. With
  /// [companyLevelAllowed] (an owner, by the role rules) it starts as a
  /// Company-level Expense, with no station; otherwise it needs a station.
  ExpenseForm({required DateTime now, required this.companyLevelAllowed})
    : transactedAt = _toMinute(now),
      super._();

  @override
  TransactionType get type => TransactionType.expense;

  /// Whether the expense may go without a station, as a Company-level
  /// Expense.
  final bool companyLevelAllowed;

  /// When the expense happened, as an instant.
  DateTime transactedAt;

  @override
  String totalAmount = '';

  @override
  Map<String, FieldProblem> errors({required DateTime now}) => {
    if (_stationId == null && !companyLevelAllowed)
      'stationId': FieldProblem.required,
    if (transactedAt.isAfter(now)) 'transactedAt': FieldProblem.inFuture,
    ..._amount('totalAmount', totalAmount),
  };

  /// A Company-level Expense sends no stationId at all.
  @override
  Map<String, Object?> toApi() => {
    'transactionType': type.name,
    if (_stationId != null) 'stationId': _stationId,
    'transactedAt': apiDateTime(transactedAt),
    'totalAmount': totalAmount,
    'note': _note,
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
