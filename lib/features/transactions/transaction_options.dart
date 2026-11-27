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
