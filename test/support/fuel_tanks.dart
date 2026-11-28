/// Fuel tank cards on station detail, and what reloads when they change.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// The card on station detail for the tank named [name].
Finder tankCard(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(Card));

/// Scrolls [finder] to the middle of the screen, clear of the tab bar.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
}

Future<void> openTankMenu(WidgetTester tester, String name) async {
  final menu = find.descendant(
    of: tankCard(name),
    matching: find.byTooltip('Fuel tank actions'),
  );
  await scrollTo(tester, menu);
  await tester.tap(menu);
  await tester.pumpAndSettle();
}

/// Counts the loads of everything that lists fuel tanks, to check that a
/// change reloads them all.
class TankLoads {
  TankLoads(this.api)
    : _detail = _detailLoads(api),
      _list = _listLoads(api),
      _stock = _stockLoads(api);

  final FakeApi api;
  final int _detail, _list, _stock;

  static int _detailLoads(FakeApi api) => api.sent('GET', '/stations/1').length;
  static Iterable<bool> _stationsIncludes(FakeApi api) => api
      .sent('GET', '/stations')
      .map((r) => r.uri.queryParameters['include'] == 'fuelTanks');
  static int _listLoads(FakeApi api) =>
      _stationsIncludes(api).where((stock) => !stock).length;
  static int _stockLoads(FakeApi api) =>
      _stationsIncludes(api).where((stock) => stock).length;

  /// Station detail has reloaded; going back to the Stations list and then
  /// to Home shows each reloading too.
  Future<void> expectAllReloaded(WidgetTester tester) async {
    expect(_detailLoads(api), greaterThan(_detail));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_listLoads(api), greaterThan(_list));
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(_stockLoads(api), greaterThan(_stock));
  }
}
