import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/formatting.dart';

void main() {
  group('money', () {
    test('groups thousands and hides .00', () {
      expect(formatMoney(parseDecimal('1250000.00')), '1,250,000 Ks');
    });

    test('shows the cents when there are any', () {
      expect(formatMoney(parseDecimal('3500.50')), '3,500.50 Ks');
      expect(formatMoney(parseDecimal('0.05')), '0.05 Ks');
      expect(formatMoney(parseDecimal('999')), '999 Ks');
    });

    test('keeps every digit of the largest amount the API stores', () {
      // decimal(12,2): a double can't hold this to the cent.
      expect(formatMoney(parseDecimal('9999999999.99')), '9,999,999,999.99 Ks');
      expect(
        formatMoney(parseDecimal('0.10') + parseDecimal('0.20')),
        '0.30 Ks',
      );
    });
  });

  group('liters', () {
    test('groups thousands and drops trailing zeros', () {
      expect(formatLiters(parseDecimal('1250.500')), '1,250.5 L');
      expect(formatLiters(parseDecimal('20000.000')), '20,000 L');
      expect(formatLiters(parseDecimal('12.25')), '12.25 L');
      expect(formatLiters(parseDecimal('0.001')), '0.001 L');
    });
  });

  group('dates and times', () {
    test('an API datetime shows in Yangon time', () {
      final instant = parseApiDateTime('2026-11-22T08:00:00.000Z');
      expect(formatDate(instant), '22 Nov 2026');
      expect(formatTime(instant), '2:30 PM');
    });

    test('a late-evening UTC instant is already the next day in Yangon', () {
      final instant = parseApiDateTime('2026-11-21T18:00:00Z');
      expect(formatDate(instant), '22 Nov 2026');
      expect(formatTime(instant), '12:30 AM');
    });

    test('an offset in the API string is respected', () {
      final instant = parseApiDateTime('2026-01-05T09:05:00+06:30');
      expect(formatDate(instant), '5 Jan 2026');
      expect(formatTime(instant), '9:05 AM');
    });

    test('noon is 12 PM', () {
      expect(formatTime(DateTime.utc(2026, 11, 22, 5, 30)), '12:00 PM');
    });
  });
}
