import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/features/transactions/transaction_form.dart';
import 'package:ttfuel_app/transaction_type.dart';

/// 10:00 Yangon time, 22 Nov 2026.
final now = DateTime.utc(2026, 11, 22, 3, 30);

void main() {
  group('total amount', () {
    test('fills in as liter price × total liters, to 2 places', () {
      final form = TransactionForm.buy(now: now)
        ..literPrice = '3500'
        ..totalLiter = '120.5';
      expect(form.totalAmount, '421750');

      form
        ..literPrice = '3333.33'
        ..totalLiter = '1.15';
      expect(form.totalAmount, '3833.33');
    });

    test('stops following once edited directly', () {
      final form = TransactionForm.buy(now: now)
        ..literPrice = '3500'
        ..totalLiter = '100'
        ..totalAmount = '349000';
      form
        ..literPrice = '3600'
        ..totalLiter = '200';
      expect(form.totalAmount, '349000');
    });

    test('stays empty until both factors are numbers', () {
      final form = TransactionForm.buy(now: now)..literPrice = '3500';
      expect(form.totalAmount, '');
    });
  });

  test('a buy happens now unless told otherwise, to the minute', () {
    final form = TransactionForm.buy(
      now: DateTime.utc(2026, 11, 22, 3, 30, 45, 120),
    );
    expect(form.transactedAt, DateTime.utc(2026, 11, 22, 3, 30));
  });

  group('a buy', () {
    TransactionForm complete() => TransactionForm.buy(now: now)
      ..stationId = 1
      ..fuelTankId = 11
      ..literPrice = '3500'
      ..totalLiter = '100';

    test('needs a station, a fuel tank, liter price and total liters', () {
      expect(TransactionForm.buy(now: now).errors(now: now), {
        'stationId': FieldProblem.required,
        'fuelTankId': FieldProblem.required,
        'literPrice': FieldProblem.required,
        'totalLiter': FieldProblem.required,
        'totalAmount': FieldProblem.required,
      });
      expect(complete().errors(now: now), isEmpty);
    });

    test('refuses amounts under 0.01', () {
      final form = complete()
        ..literPrice = '0'
        ..totalLiter = '0.001'
        ..totalAmount = '0.00';
      expect(form.errors(now: now), {
        'literPrice': FieldProblem.belowMinimum,
        'totalLiter': FieldProblem.belowMinimum,
        'totalAmount': FieldProblem.belowMinimum,
      });
    });

    test('refuses a time in the future', () {
      final form = complete()
        ..transactedAt = now.add(const Duration(minutes: 1));
      expect(form.errors(now: now), {'transactedAt': FieldProblem.inFuture});
      expect((complete()..transactedAt = now).errors(now: now), isEmpty);
    });

    test('changing the station clears the fuel tank', () {
      final form = complete()..stationId = 2;
      expect(form.fuelTankId, isNull);
      expect((complete()..stationId = 1).fuelTankId, 11);
    });

    test('is sent as the API takes it', () {
      final form = complete()
        ..totalAmount = '349000.50'
        ..note = 'Delivery';
      expect(form.toApi(), {
        'transactionType': 'buy',
        'stationId': 1,
        'fuelTankId': 11,
        'transactedAt': '2026-11-22T10:00:00+06:30',
        'literPrice': '3500',
        'totalLiter': '100',
        'totalAmount': '349000.50',
        'note': 'Delivery',
      });
      expect(complete().toApi()['note'], isNull);
    });
  });

  test('only a buy can be recorded so far', () {
    expect(TransactionType.values.where(TransactionForm.canRecord), [
      TransactionType.buy,
    ]);
  });

  test('liter price starts empty on every new entry', () {
    TransactionForm.buy(now: now).literPrice = '3500';
    expect(TransactionForm.buy(now: now).literPrice, '');
  });
}
