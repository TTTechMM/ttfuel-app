import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../clock.dart';
import '../../formatting.dart';

/// The period and station Home's figures cover. Home's transaction totals
/// and Profit card both read it, so they always cover the same days and
/// stations.
class HomeFilter {
  const HomeFilter({required this.start, required this.end, this.stationId});

  /// First and last calendar days, both included, on the Yangon clock.
  final DateTime start;
  final DateTime end;

  /// `null` for every station.
  final int? stationId;

  /// The filter as API query parameters, always with explicit dates.
  Map<String, Object?> get query => {
    'startDate': apiDate(start),
    'endDate': apiDate(end),
    'stationId': ?stationId,
  };
}

class HomeFilterController extends Notifier<HomeFilter> {
  /// This month so far: the first of the month through today, in Yangon.
  @override
  HomeFilter build() {
    final today = yangonDate(ref.read(clockProvider)());
    return HomeFilter(start: DateTime.utc(today.year, today.month), end: today);
  }

  void setPeriod(DateTime start, DateTime end) => state = HomeFilter(
    start: _dateOnly(start),
    end: _dateOnly(end),
    stationId: state.stationId,
  );

  void setStation(int? stationId) => state = HomeFilter(
    start: state.start,
    end: state.end,
    stationId: stationId,
  );

  /// Back to every station if [stationId], now deleted, was the one shown.
  void forgetStation(int stationId) {
    if (state.stationId == stationId) setStation(null);
  }

  /// A date picker's local midnight as the calendar date it names.
  static DateTime _dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);
}

final homeFilterProvider =
    NotifierProvider.autoDispose<HomeFilterController, HomeFilter>(
      HomeFilterController.new,
    );
