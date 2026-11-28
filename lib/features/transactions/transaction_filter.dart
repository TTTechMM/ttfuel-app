import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../clock.dart';
import '../../formatting.dart';
import '../../fuel_type.dart';
import '../../transaction_type.dart';

/// Whether the list leaves out, includes, or shows only Deleted
/// transactions: the API's `trashed`.
enum DeletedFilter {
  exclude('without'),
  include('with'),
  only('only');

  const DeletedFilter(this.api);

  final String api;
}

/// What the Transactions list shows.
class TransactionFilter {
  const TransactionFilter({
    required this.start,
    required this.end,
    this.stationId,
    this.fuelType,
    this.type,
    this.deleted = DeletedFilter.exclude,
  });

  /// First and last calendar days, both included, on the Yangon clock.
  final DateTime start;
  final DateTime end;

  /// `null` for every station, fuel type, or transaction type.
  final int? stationId;
  final FuelType? fuelType;
  final TransactionType? type;
  final DeletedFilter deleted;

  /// The filter as API query parameters, always with explicit dates.
  Map<String, Object?> get query => {
    'startDate': apiDate(start),
    'endDate': apiDate(end),
    'stationId': ?stationId,
    'fuelType': ?fuelType?.name,
    'transactionType': ?type?.name,
    'trashed': deleted.api,
  };
}

class TransactionFilterController extends Notifier<TransactionFilter> {
  /// This month so far, in Yangon, for everything but Deleted transactions.
  @override
  TransactionFilter build() {
    final today = yangonDate(ref.read(clockProvider)());
    return TransactionFilter(
      start: DateTime.utc(today.year, today.month),
      end: today,
    );
  }

  void apply(TransactionFilter filter) => state = filter;

  /// Back to every station if [stationId], now deleted, was the one
  /// filtered on. The rest of the filter stays.
  void forgetStation(int stationId) {
    if (state.stationId != stationId) return;
    state = TransactionFilter(
      start: state.start,
      end: state.end,
      fuelType: state.fuelType,
      type: state.type,
      deleted: state.deleted,
    );
  }
}

final transactionFilterProvider =
    NotifierProvider<TransactionFilterController, TransactionFilter>(
      TransactionFilterController.new,
    );
