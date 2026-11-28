import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/paged_list.dart';
import '../../formatting.dart';
import '../../l10n/l10n.dart';
import '../../transaction_type.dart';
import '../../widgets/failure_view.dart';
import '../../widgets/transaction_type_icon.dart';
import 'record_transaction_screen.dart';
import 'transaction.dart';
import 'transaction_filter_sheet.dart';
import 'transactions_data.dart';

/// The Transactions tab: the company's transactions under the current
/// filter, newest first, a page at a time as the list scrolls.
class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.tabTransactions),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: context.l10n.filter,
            onPressed: () => showTransactionFilterSheet(context),
          ),
        ],
      ),
      body: const _TransactionList(),
      floatingActionButton: FloatingActionButton(
        tooltip: context.l10n.recordTransaction,
        onPressed: () => showRecordChoice(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _TransactionList extends ConsumerWidget {
  const _TransactionList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(transactionListProvider);
    final value = list.value;
    if (value == null) {
      return list.hasError && !list.isLoading
          ? FailureView(
              error: list.error!,
              onRetry: () => ref.invalidate(transactionListProvider),
            )
          : const Center(child: CircularProgressIndicator());
    }

    final items = value.items;
    final controller = ref.read(transactionListProvider.notifier);
    final Widget? footer = switch (value) {
      PagedList(:final loadMoreFailure?) => FailureView(
        error: loadMoreFailure,
        onRetry: controller.loadMore,
      ),
      PagedList(hasMore: true) => _LoadMore(controller.loadMore),
      _ => null,
    };

    return RefreshIndicator(
      onRefresh: () => ref
          .refresh(transactionListProvider.future)
          .then<void>((_) {}, onError: (_) {}),
      child: Column(
        children: [
          if (list.isLoading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: items.isEmpty && footer == null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(48),
                        child: Text(
                          context.l10n.noTransactions,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: items.length + (footer == null ? 0 : 1),
                    itemBuilder: (_, i) =>
                        i < items.length ? _TransactionRow(items[i]) : footer!,
                  ),
          ),
        ],
      ),
    );
  }
}

/// The end of the loaded list: asks for the next page once scrolled into
/// view, and shows a spinner until it arrives.
class _LoadMore extends StatefulWidget {
  const _LoadMore(this.loadMore);

  final VoidCallback loadMore;

  @override
  State<_LoadMore> createState() => _LoadMoreState();
}

class _LoadMoreState extends State<_LoadMore> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.loadMore());
  }

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Center(child: CircularProgressIndicator()),
  );
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow(this.transaction);

  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = transaction;
    final grey = t.isDeleted ? Theme.of(context).disabledColor : null;
    final fuel = switch (t.fuelType) {
      final type? => l10n.fuelTypeLabel(type),
      null => l10n.transactionTypeLabel(TransactionType.expense),
    };
    return ListTile(
      textColor: grey,
      iconColor: grey,
      leading: Icon(t.isDeleted ? Icons.delete_outline : t.type.icon),
      title: Text(
        '${l10n.transactionTypeLabel(t.type)} · '
        '${t.stationName ?? l10n.companyLevel}',
      ),
      subtitle: Text(
        [
          fuel,
          formatDate(t.transactedAt),
          if (t.isDeleted) l10n.deleted,
        ].join(' · '),
      ),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            formatMoney(t.totalAmount),
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: grey),
          ),
          if (t.totalLiter case final liters?)
            Text(
              formatLiters(liters),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: grey),
            ),
        ],
      ),
      onTap: () => context.go('/transactions/${t.id}'),
    );
  }
}
