import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/utils/formatters.dart';

void main() {
  group('Money', () {
    test('is exact where doubles drift', () {
      // 0.1 + 0.2 != 0.3 in binary floating point.
      expect(const Money(10) + const Money(20), const Money(30));
      var total = Money.zero;
      for (var i = 0; i < 1000; i++) {
        total += const Money(1); // 1000 × ₹0.01
      }
      expect(total, const Money.rupees(10));
    });

    test('multiplies by quantity exactly', () {
      expect(const Money(245035) * 7, const Money(1715245));
    });

    test('dividedBy rounds half away from zero', () {
      expect(const Money(10).dividedBy(3), const Money(3));
      expect(const Money(5).dividedBy(2), const Money(3));
      expect(const Money(-5).dividedBy(2), const Money(-3));
    });

    test('scaled applies a single rounding step', () {
      // 3 shares cost ₹10.00 total; keep 2 → ₹6.67 basis remains.
      expect(const Money(1000).scaled(2, 3), const Money(667));
      expect(const Money(1000).scaled(3, 3), const Money(1000));
      expect(const Money(1000).scaled(0, 3), Money.zero);
    });

    test('percentOf guards zero base', () {
      expect(const Money(50).percentOf(Money.zero), 0);
      expect(const Money(50).percentOf(const Money(1000)), 5);
    });
  });

  group('Formatters', () {
    test('formats with Indian grouping straight from paise', () {
      expect(Formatters.money(const Money(100000000)), '₹10,00,000.00');
      expect(Formatters.money(const Money(123456789)), '₹12,34,567.89');
      expect(Formatters.price(const Money(5)), '0.05');
      expect(Formatters.price(const Money(99900)), '999.00');
      expect(Formatters.money(const Money(-150)), '-₹1.50');
    });

    test('signed variants', () {
      expect(Formatters.signedMoney(const Money(1250)), '+₹12.50');
      expect(Formatters.signedMoney(const Money(-1250)), '-₹12.50');
      expect(Formatters.signedMoney(Money.zero), '₹0.00');
      expect(Formatters.signedPercent(1.234), '+1.23%');
      expect(Formatters.signedPercent(-0.001), '0.00%');
    });

    test('quantity grouping', () {
      expect(Formatters.quantity(100000), '1,00,000');
      expect(Formatters.quantity(999), '999');
    });
  });
}
