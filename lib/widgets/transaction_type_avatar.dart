import 'package:flutter/material.dart';

import '../theme.dart';
import '../transaction_type.dart';
import 'transaction_type_icon.dart';

/// A transaction type's icon on a soft tint of its colour, so the type reads
/// at a glance. A deleted transaction shows a grey bin instead.
class TransactionTypeAvatar extends StatelessWidget {
  const TransactionTypeAvatar(this.type, {super.key, this.deleted = false});

  final TransactionType type;
  final bool deleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (deleted) {
      return CircleAvatar(
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
        child: Icon(Icons.delete_outline, color: theme.disabledColor),
      );
    }
    final swatch = theme.extension<TransactionTypeColors>()!.of(type);
    return CircleAvatar(
      backgroundColor: swatch.background,
      child: Icon(type.icon, color: swatch.foreground),
    );
  }
}
