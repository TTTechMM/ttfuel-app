import 'package:flutter/material.dart';

import '../transaction_type.dart';

/// How each transaction type is pictured: fuel in, fuel out, money out.
extension TransactionTypeIcon on TransactionType {
  IconData get icon => switch (this) {
    TransactionType.buy => Icons.south_west,
    TransactionType.sell => Icons.north_east,
    TransactionType.expense => Icons.payments_outlined,
  };
}
