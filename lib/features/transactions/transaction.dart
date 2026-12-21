import 'package:decimal/decimal.dart';

import '../../api/api_enum.dart';
import '../../formatting.dart';
import '../../fuel_type.dart';
import '../../transaction_type.dart';

/// A transaction as `GET /transactions` and `GET /transactions/:id` return
/// it. Fields a type doesn't use (a buy's pump, an expense's liters) are
/// `null`.
class Transaction {
  const Transaction({
    required this.id,
    required this.type,
    required this.stationName,
    required this.fuelTankName,
    required this.fuelType,
    required this.fuelPumpName,
    required this.employeeName,
    required this.transactedAt,
    required this.startedAt,
    required this.endedAt,
    required this.literPrice,
    required this.transportCharge,
    required this.totalLiter,
    required this.totalAmount,
    required this.note,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });

  factory Transaction.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    Map<String, Object?>? relation(String key) =>
        map[key] as Map<String, Object?>?;
    String? name(String key) => relation(key)?['name'] as String?;
    DateTime? instant(String key) {
      final value = map[key] as String?;
      return value == null ? null : parseApiDateTime(value);
    }

    Decimal? decimal(String key) => parseOptionalDecimal(map[key]);

    final tank = relation('fuelTank');
    return Transaction(
      id: map['id'] as int,
      type: TransactionType.values.fromApi(map['transactionType']),
      stationName: name('station'),
      fuelTankName: name('fuelTank'),
      fuelType: tank == null ? null : FuelType.values.fromApi(tank['fuelType']),
      fuelPumpName: name('fuelPump'),
      employeeName: name('employee'),
      transactedAt: instant('transactedAt')!,
      startedAt: instant('startedAt'),
      endedAt: instant('endedAt'),
      literPrice: decimal('literPrice'),
      transportCharge: decimal('transportCharge'),
      totalLiter: decimal('totalLiter'),
      totalAmount: decimal('totalAmount')!,
      note: map['note'] as String?,
      createdAt: instant('createdAt')!,
      updatedAt: instant('updatedAt')!,
      deletedAt: instant('deletedAt'),
    );
  }

  final int id;
  final TransactionType type;

  /// `null` for a Company-level Expense.
  final String? stationName;
  final String? fuelTankName;

  /// The fuel tank's fuel type; `null` for an expense.
  final FuelType? fuelType;
  final String? fuelPumpName;
  final String? employeeName;
  final DateTime transactedAt;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final Decimal? literPrice;

  /// A buy's Transport Charge per liter; `null` for a sell or an expense.
  final Decimal? transportCharge;
  final Decimal? totalLiter;
  final Decimal totalAmount;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  /// See Deleted in GLOSSARY.md: listed only when the filter asks.
  bool get isDeleted => deletedAt != null;
}
