import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../fuel_type.dart';
import '../../l10n/l10n.dart';
import '../../widgets/async_section.dart';
import '../../widgets/failure_view.dart';
import 'fuel_tanks_data.dart';
import 'stations_data.dart';

/// Add a fuel tank to a station (`POST /fuel-tanks`), or edit one
/// (`PATCH /fuel-tanks/:id`) when [tankId] is given. A new tank starts
/// empty; its stock changes only through Buys, Sells and Fuel Transfers.
class FuelTankFormScreen extends StatelessWidget {
  const FuelTankFormScreen({super.key, required this.stationId, this.tankId});

  /// The routes' paths under a station.
  static const addPath = 'tanks/new';
  static const editPath = 'tanks/:tankId/edit';
  static String editPathFor(int tankId) => 'tanks/$tankId/edit';

  final int stationId;
  final int? tankId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tankId = this.tankId;
    return Scaffold(
      appBar: AppBar(
        title: Text(tankId == null ? l10n.addFuelTank : l10n.editFuelTank),
      ),
      body: SingleChildScrollView(
        child: tankId == null
            ? _TankForm(stationId: stationId)
            : AsyncSection(
                provider: stationDetailProvider(stationId),
                builder: (_, station) {
                  final tank = station.tanks
                      .where((t) => t.id == tankId)
                      .firstOrNull;
                  if (tank == null) {
                    return Center(
                      child: Text(failureMessage(l10n, const NotFound(null))),
                    );
                  }
                  return _TankForm(
                    key: ObjectKey(tank),
                    stationId: stationId,
                    tank: tank,
                  );
                },
              ),
      ),
    );
  }
}

class _TankForm extends ConsumerStatefulWidget {
  const _TankForm({super.key, required this.stationId, this.tank});

  final int stationId;

  /// The tank being edited; `null` when adding one.
  final StationTank? tank;

  @override
  ConsumerState<_TankForm> createState() => _TankFormState();
}

class _TankFormState extends ConsumerState<_TankForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.tank?.stock.name);
  late final _capacity = TextEditingController(
    text: widget.tank?.stock.capacity.toString(),
  );
  late FuelType? _fuelType = widget.tank?.stock.fuelType;
  Rejected? _rejected;
  bool _saving = false;

  /// The API refuses a fuel type change while the tank holds fuel.
  bool get _fuelTypeLocked =>
      (widget.tank?.stock.currentAmount ?? Decimal.zero) > Decimal.zero;

  @override
  void dispose() {
    _name.dispose();
    _capacity.dispose();
    super.dispose();
  }

  String? _validateCapacity(String? text) {
    final value = Decimal.tryParse(text?.trim() ?? '');
    if (value == null || value < Decimal.parse('0.01')) {
      return context.l10n.capacityTooSmall;
    }
    return null;
  }

  /// What to send: every field for a new tank, only the changed ones for
  /// an edit.
  Map<String, Object?> _body() {
    final tank = widget.tank;
    final capacity = _capacity.text.trim();
    if (tank == null) {
      return {
        'stationId': widget.stationId,
        'name': _name.text,
        'fuelType': _fuelType?.name,
        'capacity': capacity,
      };
    }
    return {
      if (_name.text != tank.stock.name) 'name': _name.text,
      if (_fuelType != tank.stock.fuelType) 'fuelType': _fuelType?.name,
      if (Decimal.tryParse(capacity) != tank.stock.capacity)
        'capacity': capacity,
    };
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final tank = widget.tank;
    final body = _body();
    if (body.isEmpty) {
      router.pop();
      return;
    }
    setState(() {
      _saving = true;
      _rejected = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      if (tank == null) {
        await api.post('/fuel-tanks', body, decode: (_) {});
      } else {
        await api.patch('/fuel-tanks/${tank.id}', body, decode: (_) {});
      }
      fuelTanksChanged(ref, widget.stationId);
      messenger.showSnackBar(
        SnackBar(content: Text(tank == null ? l10n.fuelTankAdded : l10n.saved)),
      );
      router.pop();
    } on Rejected catch (rejected) {
      if (mounted) setState(() => _rejected = rejected);
      if (rejected.errors.isEmpty) {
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Form(
      key: _form,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _name,
              decoration: InputDecoration(
                labelText: l10n.name,
                errorText: _rejected?.errorFor('name'),
              ),
            ),
            DropdownButtonFormField<FuelType>(
              isExpanded: true,
              initialValue: _fuelType,
              decoration: InputDecoration(
                labelText: l10n.fuelType,
                helperText: _fuelTypeLocked ? l10n.fuelTypeLocked : null,
                errorText: _rejected?.errorFor('fuelType'),
              ),
              items: [
                for (final type in FuelType.values)
                  DropdownMenuItem(
                    value: type,
                    child: Text(l10n.fuelTypeLabel(type)),
                  ),
              ],
              onChanged: _fuelTypeLocked
                  ? null
                  : (type) => setState(() => _fuelType = type),
            ),
            TextFormField(
              controller: _capacity,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: _validateCapacity,
              decoration: InputDecoration(
                labelText: l10n.capacityLiters,
                errorText: _rejected?.errorFor('capacity'),
              ),
            ),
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
}
