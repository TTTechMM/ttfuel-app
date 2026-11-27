import 'package:flutter/material.dart';

import '../../formatting.dart';
import '../../l10n/l10n.dart';
import '../../transaction_type.dart';
import '../../widgets/async_section.dart';
import 'transaction.dart';
import 'transactions_data.dart';

/// Everything the API returns about one transaction, leaving out what its
/// type has no part in.
class TransactionDetailScreen extends StatelessWidget {
  const TransactionDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    final provider = transactionProvider(id);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.transaction)),
      body: PullToRefresh(
        providers: [provider],
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            AsyncSection(
              provider: provider,
              builder: (_, transaction) => _Details(transaction),
            ),
          ],
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details(this.transaction);

  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = transaction;
    String when(DateTime instant) =>
        '${formatDate(instant)}, ${formatTime(instant)}';
    return Column(
      children: [
        _Row(l10n.transactionType, l10n.transactionTypeLabel(t.type)),
        _Row(l10n.station, t.stationName ?? l10n.companyLevel),
        if (t.fuelTankName case final tank?)
          _Row(l10n.fuelTank, switch (t.fuelType) {
            final type? => '$tank · ${l10n.fuelTypeLabel(type)}',
            null => tank,
          }),
        if (t.fuelPumpName case final pump?) _Row(l10n.fuelPump, pump),
        if (t.employeeName case final employee?) _Row(l10n.employee, employee),
        if (t.type == TransactionType.sell) ...[
          if (t.startedAt case final started?)
            _Row(l10n.startedAt, when(started)),
          if (t.endedAt case final ended?) _Row(l10n.endedAt, when(ended)),
        ] else
          _Row(l10n.date, when(t.transactedAt)),
        if (t.literPrice case final price?)
          _Row(l10n.literPrice, formatMoney(price)),
        if (t.totalLiter case final liters?)
          _Row(l10n.liters, formatLiters(liters)),
        _Row(l10n.amount, formatMoney(t.totalAmount)),
        if (t.note case final note? when note.isNotEmpty) _Row(l10n.note, note),
        const Divider(),
        _Row(l10n.createdAt, when(t.createdAt)),
        if (t.updatedAt != t.createdAt) _Row(l10n.updatedAt, when(t.updatedAt)),
        if (t.deletedAt case final deleted?)
          _Row(l10n.deletedAt, when(deleted)),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) =>
      ListTile(title: Text(label), subtitle: Text(value));
}
