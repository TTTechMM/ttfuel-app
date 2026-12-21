import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../formatting.dart';
import '../../l10n/l10n.dart';
import '../../transaction_type.dart';
import '../../widgets/async_section.dart';
import '../../widgets/failure_view.dart';
import 'transaction.dart';
import 'transaction_changes.dart';
import 'transactions_data.dart';

/// Everything the API returns about one transaction, leaving out what its
/// type has no part in. A live one's note can be edited and it can be
/// deleted; a deleted one is read-only.
class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = transactionProvider(id);
    final transaction = ref.watch(provider).value;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.transaction),
        actions: [
          if (transaction != null && !transaction.isDeleted)
            _Actions(transaction),
        ],
      ),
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
        if (t.type == TransactionType.sell) ...[
          // A sell without an employee is credited to no one.
          _Row(l10n.employee, t.employeeName ?? '-'),
          if (t.startedAt case final started?)
            _Row(l10n.startedAt, when(started)),
          if (t.endedAt case final ended?) _Row(l10n.endedAt, when(ended)),
        ] else
          _Row(l10n.date, when(t.transactedAt)),
        if (t.literPrice case final price?)
          _Row(l10n.literPrice, formatMoney(price)),
        if (t.transportCharge case final charge?)
          _Row(l10n.transportChargePerLiter, formatMoney(charge)),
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

/// Edit note and Delete, for a transaction that isn't deleted.
class _Actions extends ConsumerStatefulWidget {
  const _Actions(this.transaction);

  final Transaction transaction;

  @override
  ConsumerState<_Actions> createState() => _ActionsState();
}

class _ActionsState extends ConsumerState<_Actions> {
  bool _busy = false;

  String get _path => '/transactions/${widget.transaction.id}';

  /// Runs [change] against the API, then reloads what it affects. A failure,
  /// such as the server refusing a delete, shows the server's reason.
  Future<bool> _send(Future<void> Function() change, String done) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await change();
      reloadAfterTransactionChange(ref);
      messenger.showSnackBar(SnackBar(content: Text(done)));
      return true;
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(content: Text(failureMessage(l10n, failure))),
      );
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editNote() async {
    final l10n = context.l10n;
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(widget.transaction.note ?? ''),
    );
    if (note == null || !mounted) return;
    await _send(
      () => ref.read(apiClientProvider).patch(_path, {
        'note': note,
      }, decode: Transaction.fromJson),
      l10n.noteSaved,
    );
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteTransactionQuestion),
        content: Text(_stockEffect(l10n, widget.transaction)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final router = GoRouter.of(context);
    final deleted = await _send(
      () => ref.read(apiClientProvider).delete(_path),
      l10n.transactionDeleted,
    );
    if (deleted) router.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.edit_note),
          tooltip: l10n.editNote,
          onPressed: _busy ? null : _editNote,
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: l10n.deleteTransaction,
          onPressed: _busy ? null : _delete,
        ),
      ],
    );
  }
}

/// What deleting [t] does to stock, and that it is final.
String _stockEffect(L10n l10n, Transaction t) {
  final liters = formatLiters(t.totalLiter ?? Decimal.zero);
  final tank = t.fuelTankName ?? '';
  return switch (t.type) {
    TransactionType.buy => l10n.deleteBuyEffect(liters, tank),
    TransactionType.sell => l10n.deleteSellEffect(liters, tank),
    TransactionType.expense => l10n.deleteExpenseEffect,
  };
}

/// Asks for the new note; pops it, or `null` when cancelled.
class _NoteDialog extends StatefulWidget {
  const _NoteDialog(this.note);

  final String note;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _note = TextEditingController(text: widget.note);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.editNote),
      content: TextField(
        controller: _note,
        autofocus: true,
        maxLines: null,
        decoration: InputDecoration(labelText: l10n.note),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _note.text),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
