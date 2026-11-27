import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import 'transaction.dart';
import 'transaction_filter.dart';

/// How many transactions one page of the list holds.
const transactionPageSize = 20;

/// Page [page] (from 1) of the list under the current filter.
final transactionPageProvider = FutureProvider.autoDispose
    .family<ApiPage<Transaction>, int>((ref, page) {
      final filter = ref.watch(transactionFilterProvider);
      return ref
          .read(apiClientProvider)
          .getPage(
            '/transactions',
            query: {'page': page, 'size': transactionPageSize, ...filter.query},
            decodeItem: Transaction.fromJson,
          );
    });

/// How many pages the list has asked for so far. Back to 1 whenever the
/// filter changes.
class LoadedPagesController extends Notifier<int> {
  @override
  int build() {
    ref.watch(transactionFilterProvider);
    return 1;
  }

  void loadMore() => state++;
}

final loadedPagesProvider = NotifierProvider<LoadedPagesController, int>(
  LoadedPagesController.new,
);

/// One transaction, with everything the API returns about it.
final transactionProvider = FutureProvider.autoDispose.family<Transaction, int>(
  (ref, id) => ref
      .read(apiClientProvider)
      .get('/transactions/$id', decode: Transaction.fromJson),
);
