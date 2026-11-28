import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../clock.dart';
import '../../formatting.dart';
import '../../fuel_type.dart';
import '../../l10n/l10n.dart';
import '../../transaction_type.dart';
import '../options/options_data.dart';
import 'transaction_filter.dart';

/// Opens the sheet that sets the Transactions list's filter. Nothing
/// changes until Apply.
Future<void> showTransactionFilterSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _FilterSheet(),
    );

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet();

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late DateTime _start;
  late DateTime _end;
  int? _stationId;
  FuelType? _fuelType;
  TransactionType? _type;
  late DeletedFilter _deleted;

  @override
  void initState() {
    super.initState();
    final filter = ref.read(transactionFilterProvider);
    _start = filter.start;
    _end = filter.end;
    _stationId = filter.stationId;
    _fuelType = filter.fuelType;
    _type = filter.type;
    _deleted = filter.deleted;
    // Home keeps the station list loaded; offer any station added since.
    ref.invalidate(stationOptionsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stations = ref.watch(stationOptionsProvider).value ?? const [];
    InputDecoration labelled(String label) =>
        InputDecoration(labelText: label, border: const OutlineInputBorder());
    const gap = SizedBox(height: 12);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.filter, style: Theme.of(context).textTheme.titleLarge),
          gap,
          OutlinedButton.icon(
            icon: const Icon(Icons.date_range),
            label: Text('${formatDay(_start)} – ${formatDay(_end)}'),
            onPressed: _pickPeriod,
          ),
          gap,
          DropdownButtonFormField<int?>(
            isExpanded: true,
            initialValue: _stationId,
            decoration: labelled(l10n.station),
            items: [
              DropdownMenuItem(child: Text(l10n.allStations)),
              for (final station in stations)
                DropdownMenuItem(value: station.id, child: Text(station.name)),
            ],
            onChanged: (id) => setState(() => _stationId = id),
          ),
          gap,
          DropdownButtonFormField<FuelType?>(
            isExpanded: true,
            initialValue: _fuelType,
            decoration: labelled(l10n.fuelType),
            items: [
              DropdownMenuItem(child: Text(l10n.allFuelTypes)),
              for (final type in FuelType.values)
                DropdownMenuItem(
                  value: type,
                  child: Text(l10n.fuelTypeLabel(type)),
                ),
            ],
            onChanged: (type) => setState(() => _fuelType = type),
          ),
          gap,
          DropdownButtonFormField<TransactionType?>(
            isExpanded: true,
            initialValue: _type,
            decoration: labelled(l10n.transactionType),
            items: [
              DropdownMenuItem(child: Text(l10n.allTransactionTypes)),
              for (final type in TransactionType.values)
                DropdownMenuItem(
                  value: type,
                  child: Text(l10n.transactionTypeLabel(type)),
                ),
            ],
            onChanged: (type) => setState(() => _type = type),
          ),
          gap,
          Text(l10n.deletedTransactions),
          const SizedBox(height: 4),
          SegmentedButton<DeletedFilter>(
            segments: [
              ButtonSegment(
                value: DeletedFilter.exclude,
                label: Text(l10n.deletedExclude),
              ),
              ButtonSegment(
                value: DeletedFilter.include,
                label: Text(l10n.deletedInclude),
              ),
              ButtonSegment(
                value: DeletedFilter.only,
                label: Text(l10n.deletedOnly),
              ),
            ],
            selected: {_deleted},
            onSelectionChanged: (s) => setState(() => _deleted = s.single),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _apply, child: Text(l10n.apply)),
        ],
      ),
    );
  }

  Future<void> _pickPeriod() async {
    final today = yangonDate(ref.read(clockProvider)());
    DateTime local(DateTime d) => DateTime(d.year, d.month, d.day);
    final picked = await showDateRangePicker(
      context: context,
      helpText: context.l10n.period,
      firstDate: DateTime(2000),
      lastDate: local(today),
      initialDateRange: DateTimeRange(start: local(_start), end: local(_end)),
    );
    if (picked == null) return;
    DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);
    setState(() {
      _start = dateOnly(picked.start);
      _end = dateOnly(picked.end);
    });
  }

  void _apply() {
    ref
        .read(transactionFilterProvider.notifier)
        .apply(
          TransactionFilter(
            start: _start,
            end: _end,
            stationId: _stationId,
            fuelType: _fuelType,
            type: _type,
            deleted: _deleted,
          ),
        );
    Navigator.of(context).pop();
  }
}
