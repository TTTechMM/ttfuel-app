import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../home/home_data.dart';

/// The fuel tanks at one station, for the buy form's picker.
final fuelTankOptionsProvider = FutureProvider.autoDispose
    .family<List<PickerOption>, int>(
      (ref, stationId) => ref
          .read(apiClientProvider)
          .get(
            '/options/fuel-tanks',
            query: {'stationId': stationId, 'pagination': false},
            decode: (data) => [
              for (final option in data as List) PickerOption.fromJson(option),
            ],
          ),
    );

/// The fuel pumps at one station, for the sell form's picker, each named
/// "`<pump>` (`<tank>`)".
final fuelPumpOptionsProvider = FutureProvider.autoDispose
    .family<List<PickerOption>, int>(
      (ref, stationId) => ref
          .read(apiClientProvider)
          .get(
            '/options/fuel-pumps',
            query: {'stationId': stationId, 'pagination': false},
            decode: (data) => [
              for (final option in data as List) PickerOption.fromJson(option),
            ],
          ),
    );

/// The company's active employees, for the sell form's picker. Employees
/// have no station, so the list doesn't follow the chosen one.
final employeeOptionsProvider = FutureProvider.autoDispose<List<PickerOption>>(
  (ref) => ref
      .read(apiClientProvider)
      .get(
        '/options/employees',
        query: {'pagination': false},
        decode: (data) => [
          for (final option in data as List) PickerOption.fromJson(option),
        ],
      ),
);
