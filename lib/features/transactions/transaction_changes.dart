import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../home/home_data.dart';
import '../profit/profit_data.dart';
import 'transactions_data.dart';

/// After a transaction is recorded, edited or deleted: reload everything
/// that shows transactions, stock or totals (stories 38 and 106), so no
/// screen keeps what the change made stale.
void reloadAfterTransactionChange(WidgetRef ref) => ref
  ..invalidate(loadedPagesProvider)
  ..invalidate(transactionPageProvider)
  ..invalidate(transactionProvider)
  ..invalidate(transactionSummaryProvider)
  ..invalidate(stockProvider)
  ..invalidate(profitSummaryProvider)
  ..invalidate(profitByStationProvider)
  ..invalidate(profitByFuelTypeProvider);
