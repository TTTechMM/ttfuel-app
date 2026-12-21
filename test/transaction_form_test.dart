import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/features/transactions/transaction_form.dart';
import 'package:ttfuel_app/transaction_type.dart';

/// 10:00 Yangon time, 22 Nov 2026.
final now = DateTime.utc(2026, 11, 22, 3, 30);

void main() {
  group('total amount', () {
    test('fills in as liter price × total liters, to 2 places', () {
      final form = BuyForm(now: now)
        ..literPrice = '3500'
        ..totalLiter = '120.5';
      expect(form.totalAmount, '421750');

      form
        ..literPrice = '3333.33'
        ..totalLiter = '1.15';
      expect(form.totalAmount, '3833.33');
    });

    test('stops following once edited directly', () {
      final form = BuyForm(now: now)
        ..literPrice = '3500'
        ..totalLiter = '100'
        ..totalAmount = '349000';
      form
        ..literPrice = '3600'
        ..totalLiter = '200';
      expect(form.totalAmount, '349000');
    });

    test("adds a buy's transport charge to each liter", () {
      final form = BuyForm(now: now)
        ..literPrice = '3000'
        ..transportCharge = '50'
        ..totalLiter = '1000';
      expect(form.totalAmount, '3050000');

      form.transportCharge = '';
      expect(form.totalAmount, '3000000');
    });

    test('stays empty until both factors are numbers', () {
      final form = BuyForm(now: now)..literPrice = '3500';
      expect(form.totalAmount, '');
    });
  });

  test('a buy happens now unless told otherwise, to the minute', () {
    final form = BuyForm(now: DateTime.utc(2026, 11, 22, 3, 30, 45, 120));
    expect(form.transactedAt, DateTime.utc(2026, 11, 22, 3, 30));
  });

  group('a buy', () {
    BuyForm complete() => BuyForm(now: now)
      ..stationId = 1
      ..fuelTankId = 11
      ..literPrice = '3500'
      ..totalLiter = '100';

    test('needs a station, a fuel tank, liter price and total liters', () {
      expect(BuyForm(now: now).errors(now: now), {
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

    test('sends a transport charge only when one is entered', () {
      expect(complete().toApi().containsKey('transportCharge'), isFalse);
      expect(
        (complete()..transportCharge = '45.5').toApi()['transportCharge'],
        '45.5',
      );
    });
  });

  group('a sell', () {
    test('starts now, to the minute, and ends when it starts', () {
      final form = SellForm(now: DateTime.utc(2026, 11, 22, 3, 30, 45, 120));
      expect(form.startedAt, DateTime.utc(2026, 11, 22, 3, 30));
      expect(form.endedAt, DateTime.utc(2026, 11, 22, 3, 30));
    });

    test('ends when it starts until the end is set directly', () {
      final earlier = DateTime.utc(2026, 11, 22, 1);
      final form = SellForm(now: now)..startedAt = earlier;
      expect(form.endedAt, earlier);

      form
        ..endedAt = DateTime.utc(2026, 11, 22, 2)
        ..startedAt = DateTime.utc(2026, 11, 22, 0, 30);
      expect(form.endedAt, DateTime.utc(2026, 11, 22, 2));
    });

    SellForm complete() => SellForm(now: now)
      ..stationId = 1
      ..fuelPumpId = 12
      ..userId = 5
      ..literPrice = '3600'
      ..totalLiter = '40';

    test('needs a station, pump, liter price and total liters', () {
      expect(SellForm(now: now).errors(now: now), {
        'stationId': FieldProblem.required,
        'fuelPumpId': FieldProblem.required,
        'literPrice': FieldProblem.required,
        'totalLiter': FieldProblem.required,
        'totalAmount': FieldProblem.required,
      });
      expect(complete().errors(now: now), isEmpty);
    });

    test('needs no employee: without one the sell is credited to no one', () {
      final form = complete()..userId = null;
      expect(form.errors(now: now), isEmpty);
      expect(form.toApi(), containsPair('userId', null));
    });

    test('refuses times in the future', () {
      final later = now.add(const Duration(minutes: 1));
      expect((complete()..endedAt = later).errors(now: now), {
        'endedAt': FieldProblem.inFuture,
      });
      expect((complete()..startedAt = later).errors(now: now), {
        'startedAt': FieldProblem.inFuture,
        'endedAt': FieldProblem.inFuture,
      });
    });

    test('refuses an end before the start', () {
      final form = complete()
        ..startedAt = DateTime.utc(2026, 11, 22, 2)
        ..endedAt = DateTime.utc(2026, 11, 22, 1, 59);
      expect(form.errors(now: now), {'endedAt': FieldProblem.beforeStart});
      form.endedAt = DateTime.utc(2026, 11, 22, 2);
      expect(form.errors(now: now), isEmpty);
    });

    test('is sent as the API takes it', () {
      final form = complete()
        ..startedAt = DateTime.utc(2026, 11, 22, 0, 30)
        ..endedAt = DateTime.utc(2026, 11, 22, 3)
        ..note = 'Morning shift';
      expect(form.toApi(), {
        'transactionType': 'sell',
        'stationId': 1,
        'fuelPumpId': 12,
        'userId': 5,
        'startedAt': '2026-11-22T07:00:00+06:30',
        'endedAt': '2026-11-22T09:30:00+06:30',
        'literPrice': '3600',
        'totalLiter': '40',
        'totalAmount': '144000',
        'note': 'Morning shift',
      });
    });
  });

  group("an owner's expense", () {
    ExpenseForm start() => ExpenseForm(
      now: DateTime.utc(2026, 11, 22, 3, 30, 45),
      companyLevelAllowed: true,
    );

    test('starts Company-level, now to the minute', () {
      final form = start();
      expect(form.stationId, isNull);
      expect(form.transactedAt, now);
    });

    test('needs only a total amount', () {
      expect(start().errors(now: now), {'totalAmount': FieldProblem.required});
      expect((start()..totalAmount = '0').errors(now: now), {
        'totalAmount': FieldProblem.belowMinimum,
      });
      expect((start()..totalAmount = '50000').errors(now: now), isEmpty);
    });

    test('refuses a time in the future', () {
      final form = start()
        ..totalAmount = '50000'
        ..transactedAt = now.add(const Duration(minutes: 1));
      expect(form.errors(now: now), {'transactedAt': FieldProblem.inFuture});
    });

    test('is sent with no stationId when Company-level', () {
      final form = start()
        ..totalAmount = '50000'
        ..note = 'Office rent';
      expect(form.toApi(), {
        'transactionType': 'expense',
        'transactedAt': '2026-11-22T10:00:00+06:30',
        'totalAmount': '50000',
        'note': 'Office rent',
      });
    });

    test("is sent with the station when there's one", () {
      final form = start()
        ..stationId = 2
        ..totalAmount = '12000.50';
      expect(form.toApi(), {
        'transactionType': 'expense',
        'stationId': 2,
        'transactedAt': '2026-11-22T10:00:00+06:30',
        'totalAmount': '12000.50',
        'note': null,
      });
    });
  });

  test('a form started for a type records that type', () {
    for (final type in TransactionType.values) {
      expect(TransactionForm.start(type, now: now).type, type);
    }
  });

  group("a manager's expense", () {
    TransactionForm start() =>
        TransactionForm.start(TransactionType.expense, now: now);

    test('needs a station', () {
      final form = start()..totalAmount = '50000';
      expect(form.stationId, isNull);
      expect(form.errors(now: now), {'stationId': FieldProblem.required});
      expect((form..stationId = 2).errors(now: now), isEmpty);
    });
  });

  test('liter price starts empty on every new transaction', () {
    BuyForm(now: now).literPrice = '3500';
    expect(BuyForm(now: now).literPrice, '');
  });
}
