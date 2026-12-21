import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../clock.dart';
import '../../formatting.dart';
import '../../l10n/l10n.dart';
import '../../session/role_rules.dart';
import '../../session/session.dart';
import '../../transaction_type.dart';
import '../../widgets/failure_view.dart';
import '../../widgets/transaction_type_avatar.dart';
import '../options/options_data.dart';
import 'open_transaction_forms.dart';
import 'transaction.dart';
import 'transaction_changes.dart';
import 'transaction_form.dart';

/// The Transactions "+" choice: Buy, Sell or Expense.
Future<void> showRecordChoice(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final type in TransactionType.values)
              ListTile(
                leading: TransactionTypeAvatar(type),
                title: Text(sheet.l10n.transactionTypeLabel(type)),
                onTap: () {
                  Navigator.of(sheet).pop();
                  context.go(RecordTransactionScreen.location(type));
                },
              ),
          ],
        ),
      ),
    );

/// Records a new transaction of [type]. The rules live in
/// [TransactionForm]'s subclass for the type; this screen shows its fields, the app's and the
/// server's problems under them, and reloads what the new one changes.
class RecordTransactionScreen extends ConsumerStatefulWidget {
  const RecordTransactionScreen({super.key, required this.type});

  final TransactionType type;

  /// The route's path under Transactions.
  static const path = 'new/:type';

  static String location(TransactionType type) =>
      '/transactions/new/${type.name}';

  @override
  ConsumerState<RecordTransactionScreen> createState() =>
      _RecordTransactionScreenState();
}

class _RecordTransactionScreenState
    extends ConsumerState<RecordTransactionScreen> {
  late final TransactionForm _form = TransactionForm.start(
    widget.type,
    now: _now(),
    // A manager's until the session says otherwise, so a manager is never
    // offered an expense the server refuses.
    companyLevelAllowed: (ref.read(sessionProvider).value?.role ?? Role.manager)
        .canRecordCompanyLevelExpenses,
  );
  late final OpenTransactionForms _openForms;
  final _literPrice = TextEditingController();
  final _transportCharge = TextEditingController();
  final _totalLiter = TextEditingController();
  final _totalAmount = TextEditingController();
  final _note = TextEditingController();

  /// The app's own problems, shown once Save has been tried.
  Map<String, FieldProblem> _problems = const {};
  Rejected? _rejected;
  bool _saving = false;

  DateTime _now() => ref.read(clockProvider)();

  @override
  void initState() {
    super.initState();
    _openForms = ref.read(openTransactionFormsProvider)..opened();
    // Home keeps the station list loaded; a station added since then (in the
    // admin panel, say) must still be offered here.
    ref.invalidate(stationOptionsProvider);
  }

  @override
  void dispose() {
    _openForms.closed();
    for (final c in [
      _literPrice,
      _transportCharge,
      _totalLiter,
      _totalAmount,
      _note,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// What to show under the input for API field [field].
  String? _errorFor(String field) {
    final l10n = context.l10n;
    return _rejected?.errorFor(field) ??
        switch (_problems[field]) {
          FieldProblem.required => l10n.fieldRequired,
          FieldProblem.belowMinimum => l10n.fieldBelowMinimum,
          FieldProblem.inFuture => l10n.fieldInFuture,
          FieldProblem.beforeStart => l10n.fieldBeforeStart,
          null => null,
        };
  }

  /// Sends the amount to [_form] and shows the total it fills in.
  void _amountChanged(void Function() update) {
    setState(update);
    if (_totalAmount.text != _form.totalAmount) {
      _totalAmount.text = _form.totalAmount;
    }
  }

  /// Asks for a new [current] time and hands it to [set].
  Future<void> _pickTime(
    DateTime current,
    void Function(DateTime picked) set,
  ) async {
    final picked = await _pickYangonDateTime(current);
    if (picked != null) setState(() => set(picked));
  }

  /// Asks for a date (up to today) and then a time, in Yangon time.
  Future<DateTime?> _pickYangonDateTime(DateTime initial) async {
    final shown = initial.toUtc().add(yangonOffset);
    final today = yangonDate(_now());
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year, today.month, today.day),
      initialDate: DateTime(shown.year, shown.month, shown.day),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: shown.hour, minute: shown.minute),
    );
    if (time == null) return null;
    return DateTime.utc(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    ).subtract(yangonOffset);
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final problems = _form.errors(now: _now());
    setState(() {
      _problems = problems;
      _rejected = null;
    });
    if (problems.isNotEmpty) return;

    setState(() => _saving = true);
    try {
      await ref
          .read(apiClientProvider)
          .post('/transactions', _form.toApi(), decode: Transaction.fromJson);
      reloadAfterTransactionChange(ref);
      messenger.showSnackBar(SnackBar(content: Text(l10n.transactionRecorded)));
      if (mounted) context.pop();
    } on Rejected catch (rejected) {
      if (mounted) setState(() => _rejected = rejected);
      if (!rejected.errors.keys.any(_shownFields.contains)) {
        messenger.showSnackBar(
          SnackBar(content: Text(failureMessage(l10n, rejected))),
        );
      }
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(content: Text(failureMessage(l10n, failure))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// The API fields this form has an input for.
  static const _shownFields = {
    'stationId',
    'fuelTankId',
    'fuelPumpId',
    'userId',
    'transactedAt',
    'startedAt',
    'endedAt',
    'literPrice',
    'transportCharge',
    'totalLiter',
    'totalAmount',
    'note',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.newTransaction(l10n.transactionTypeLabel(widget.type)),
        ),
      ),
      // Not a lazy list: every field stays built, so nothing typed is lost
      // while scrolled out of view.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...switch (_form) {
              final BuyForm form => _buyFields(form),
              final SellForm form => _sellFields(form),
              final ExpenseForm form => _expenseFields(form),
            },
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buyFields(BuyForm form) => [
    _stationPicker(),
    _gap,
    _fuelTankPicker(form),
    _gap,
    _dateTimeField(
      context.l10n.transactedAt,
      form.transactedAt,
      'transactedAt',
      (t) => form.transactedAt = t,
    ),
    _gap,
    ..._fuelAmountFields(form),
    _gap,
    _noteField(),
  ];

  List<Widget> _sellFields(SellForm form) {
    final l10n = context.l10n;
    return [
      _stationPicker(),
      _gap,
      _fuelPumpPicker(form),
      _gap,
      _employeePicker(form),
      _gap,
      _dateTimeField(
        l10n.startedAt,
        form.startedAt,
        'startedAt',
        (t) => form.startedAt = t,
      ),
      _gap,
      _dateTimeField(
        l10n.endedAt,
        form.endedAt,
        'endedAt',
        (t) => form.endedAt = t,
      ),
      _gap,
      ..._fuelAmountFields(form),
      _gap,
      _noteField(),
    ];
  }

  List<Widget> _expenseFields(ExpenseForm form) => [
    _expenseStationPicker(form),
    _gap,
    _dateTimeField(
      context.l10n.transactedAt,
      form.transactedAt,
      'transactedAt',
      (t) => form.transactedAt = t,
    ),
    _gap,
    _decimalField(
      _totalAmount,
      context.l10n.totalAmount,
      'totalAmount',
      (v) => setState(() => _form.totalAmount = v),
    ),
    _gap,
    _noteField(),
  ];

  static const _gap = SizedBox(height: 12);

  InputDecoration _decoration(String label, String field, {String? helper}) =>
      InputDecoration(
        labelText: label,
        helperText: helper,
        errorText: _errorFor(field),
        border: const OutlineInputBorder(),
      );

  Widget _stationPicker() {
    final options = ref.watch(stationOptionsProvider);
    final stations = options.value ?? const [];
    return RetryablePicker(
      options: options,
      onRetry: () => ref.invalidate(stationOptionsProvider),
      picker: DropdownButtonFormField<int>(
        isExpanded: true,
        initialValue: _form.stationId,
        decoration: _decoration(context.l10n.station, 'stationId'),
        items: [
          for (final station in stations)
            DropdownMenuItem(value: station.id, child: Text(station.name)),
        ],
        onChanged: (id) => setState(() => _form.stationId = id),
      ),
    );
  }

  /// The stations, led by "Company-level (no station)" when the form allows a
  /// Company-level Expense; then that option is where it starts.
  Widget _expenseStationPicker(ExpenseForm form) {
    final options = ref.watch(stationOptionsProvider);
    final stations = options.value ?? const [];
    return RetryablePicker(
      options: options,
      onRetry: () => ref.invalidate(stationOptionsProvider),
      picker: DropdownButtonFormField<int?>(
        isExpanded: true,
        initialValue: form.stationId,
        decoration: _decoration(context.l10n.station, 'stationId'),
        items: [
          if (form.companyLevelAllowed)
            DropdownMenuItem(child: Text(context.l10n.companyLevelNoStation)),
          for (final station in stations)
            DropdownMenuItem(value: station.id, child: Text(station.name)),
        ],
        onChanged: (id) => setState(() => _form.stationId = id),
      ),
    );
  }

  Widget _fuelTankPicker(BuyForm form) {
    final stationId = _form.stationId;
    if (stationId == null) return _fuelTankDropdown(form, null, const []);
    final provider = fuelTankOptionsProvider(stationId);
    final options = ref.watch(provider);
    return RetryablePicker(
      options: options,
      onRetry: () => ref.invalidate(provider),
      picker: _fuelTankDropdown(form, stationId, options.value ?? const []),
    );
  }

  Widget _fuelTankDropdown(
    BuyForm form,
    int? stationId,
    List<PickerOption> tanks,
  ) {
    return DropdownButtonFormField<int>(
      isExpanded: true,
      // A new station starts the picker afresh.
      key: ValueKey(stationId),
      initialValue: form.fuelTankId,
      decoration: _decoration(
        context.l10n.fuelTank,
        _rejected?.errorFor('fuelTankId') == null &&
                _rejected?.errorFor('fuelPumpId') != null
            ? 'fuelPumpId'
            : 'fuelTankId',
        helper: stationId == null ? context.l10n.chooseStationFirst : null,
      ),
      items: [
        for (final tank in tanks)
          DropdownMenuItem(value: tank.id, child: Text(tank.name)),
      ],
      onChanged: stationId == null
          ? null
          : (id) => setState(() => form.fuelTankId = id),
    );
  }

  Widget _fuelPumpPicker(SellForm form) {
    final stationId = _form.stationId;
    if (stationId == null) return _fuelPumpDropdown(form, null, const []);
    final provider = fuelPumpOptionsProvider(stationId);
    final options = ref.watch(provider);
    return RetryablePicker(
      options: options,
      onRetry: () => ref.invalidate(provider),
      picker: _fuelPumpDropdown(form, stationId, options.value ?? const []),
    );
  }

  Widget _fuelPumpDropdown(
    SellForm form,
    int? stationId,
    List<PickerOption> pumps,
  ) {
    return DropdownButtonFormField<int>(
      isExpanded: true,
      // A new station starts the picker afresh.
      key: ValueKey(('fuelPump', stationId)),
      initialValue: form.fuelPumpId,
      decoration: _decoration(
        context.l10n.fuelPump,
        'fuelPumpId',
        helper: stationId == null ? context.l10n.chooseStationFirst : null,
      ),
      items: [
        for (final pump in pumps)
          DropdownMenuItem(value: pump.id, child: Text(pump.name)),
      ],
      onChanged: stationId == null
          ? null
          : (id) => setState(() => form.fuelPumpId = id),
    );
  }

  Widget _employeePicker(SellForm form) {
    final stationId = _form.stationId;
    if (stationId == null) {
      return _employeeDropdown(
        form,
        null,
        const [],
        helper: context.l10n.chooseStationFirst,
      );
    }
    final provider = employeeOptionsProvider(stationId);
    final options = ref.watch(provider);
    return RetryablePicker(
      options: options,
      onRetry: () => ref.invalidate(provider),
      picker: _employeeDropdown(
        form,
        stationId,
        options.value ?? const [],
        helper: (options.value?.isEmpty ?? false)
            ? context.l10n.noActiveEmployeesAtStation
            : null,
      ),
    );
  }

  Widget _employeeDropdown(
    SellForm form,
    int? stationId,
    List<PickerOption> employees, {
    String? helper,
  }) {
    return DropdownButtonFormField<int>(
      isExpanded: true,
      // A new station starts the picker afresh.
      key: ValueKey(('employee', stationId)),
      initialValue: form.userId,
      // Optional: left empty, the sell is credited to no one.
      decoration:
          _decoration(
            context.l10n.employeeOptional,
            'userId',
            helper: helper,
          ).copyWith(
            suffixIcon: form.userId == null
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    tooltip: context.l10n.clear,
                    onPressed: () => setState(() => form.userId = null),
                  ),
          ),
      items: [
        for (final employee in employees)
          DropdownMenuItem(value: employee.id, child: Text(employee.name)),
      ],
      onChanged: stationId == null
          ? null
          : (id) => setState(() => form.userId = id),
    );
  }

  Widget _dateTimeField(
    String label,
    DateTime value,
    String field,
    void Function(DateTime picked) set,
  ) => InkWell(
    onTap: () => _pickTime(value, set),
    child: InputDecorator(
      decoration: _decoration(
        label,
        field,
      ).copyWith(suffixIcon: const Icon(Icons.schedule)),
      child: Text('${formatDate(value)}, ${formatTime(value)}'),
    ),
  );

  /// Liter price, a buy's transport charge, total liters and the total
  /// amount they fill in.
  List<Widget> _fuelAmountFields(FuelForm form) {
    final l10n = context.l10n;
    return [
      _decimalField(
        _literPrice,
        l10n.literPrice,
        'literPrice',
        (v) => _amountChanged(() => form.literPrice = v),
      ),
      _gap,
      if (form is BuyForm) ...[
        _decimalField(
          _transportCharge,
          l10n.transportChargePerLiter,
          'transportCharge',
          (v) => _amountChanged(() => form.transportCharge = v),
        ),
        _gap,
      ],
      _decimalField(
        _totalLiter,
        l10n.totalLiter,
        'totalLiter',
        (v) => _amountChanged(() => form.totalLiter = v),
      ),
      _gap,
      _decimalField(
        _totalAmount,
        l10n.totalAmount,
        'totalAmount',
        (v) => setState(() => _form.totalAmount = v),
      ),
    ];
  }

  Widget _decimalField(
    TextEditingController controller,
    String label,
    String field,
    ValueChanged<String> onChanged,
  ) => TextField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [FilteringTextInputFormatter.allow(_decimal)],
    decoration: _decoration(label, field),
    onChanged: onChanged,
  );

  Widget _noteField() => TextField(
    controller: _note,
    maxLines: null,
    decoration: _decoration(context.l10n.note, 'note'),
    onChanged: (v) => _form.note = v,
  );
}

/// Up to 2 decimal places, as the API stores them.
final _decimal = RegExp(r'^\d*\.?\d{0,2}');
