import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../api/paged_list.dart';
import 'transaction.dart';
import 'transaction_filter.dart';

/// The Transactions tab's list under the current filter, newest first, a
/// page at a time. Starts over whenever the filter changes.
class TransactionListController extends PagedListController<Transaction> {
  @override
  String get path => '/transactions';

  @override
  Transaction decodeItem(Object? json) => Transaction.fromJson(json);

  @override
  Map<String, Object?> watchQuery() =>
      ref.watch(transactionFilterProvider).query;
}

final transactionListProvider =
    AsyncNotifierProvider.autoDispose<
      TransactionListController,
      PagedList<Transaction>
    >(TransactionListController.new);

/// One transaction, with everything the API returns about it.
final transactionProvider = FutureProvider.autoDispose.family<Transaction, int>(
  (ref, id) => ref
      .read(apiClientProvider)
      .get('/transactions/$id', decode: Transaction.fromJson),
);
