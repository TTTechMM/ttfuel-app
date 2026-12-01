import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';

/// A choice in a picker: `{ id, name }` from `/options/*`.
class PickerOption {
  const PickerOption(this.id, this.name);

  factory PickerOption.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return PickerOption(map['id'] as int, map['name'] as String);
  }

  final int id;
  final String name;
}

/// Every choice `/options/[kind]` offers for [query], unpaged.
Future<List<PickerOption>> _options(
  Ref ref,
  String kind, [
  Map<String, Object?> query = const {},
]) => ref
    .read(apiClientProvider)
    .get(
      '/options/$kind',
      query: {...query, 'pagination': false},
      decode: (data) => [
        for (final option in data as List) PickerOption.fromJson(option),
      ],
    );

/// The company's stations, for Home's and the forms' station pickers.
final stationOptionsProvider = FutureProvider.autoDispose(
  (ref) => _options(ref, 'stations'),
);

/// The fuel tanks at one station, for the buy form's picker.
final fuelTankOptionsProvider = FutureProvider.autoDispose
    .family<List<PickerOption>, int>(
      (ref, stationId) => _options(ref, 'fuel-tanks', {'stationId': stationId}),
    );

/// The fuel pumps at one station, for the sell form's picker, each named
/// "`<pump>` (`<tank>`)".
final fuelPumpOptionsProvider = FutureProvider.autoDispose
    .family<List<PickerOption>, int>(
      (ref, stationId) => _options(ref, 'fuel-pumps', {'stationId': stationId}),
    );

/// The active employees of one station, for the sell form's picker. An
/// employee belongs to exactly one station, so the list follows the chosen
/// one.
final employeeOptionsProvider = FutureProvider.autoDispose
    .family<List<PickerOption>, int>(
      (ref, stationId) => _options(ref, 'employees', {'stationId': stationId}),
    );
