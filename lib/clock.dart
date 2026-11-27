import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'formatting.dart';

/// The current time. Tests replace it with a fixed instant.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The calendar date in Yangon at [now], as midnight UTC so the phone's own
/// time zone never enters into it.
DateTime yangonDate(DateTime now) {
  final local = now.toUtc().add(yangonOffset);
  return DateTime.utc(local.year, local.month, local.day);
}
