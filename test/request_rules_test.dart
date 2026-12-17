import 'package:flutter_test/flutter_test.dart';
import 'package:irx/core/utils/request_rules.dart';

void main() {
  group('reference matching (discovery only, never substitution)', () {
    test('ignores case, spaces and separators', () {
      expect(referencesMatch('6205 2rs', '6205-2RS'), isTrue);
      expect(referencesMatch('htd5m450', 'HTD 5M-450'), isTrue);
    });
    test('different suffixes never match', () {
      expect(referencesMatch('6205-ZZ', '6205-2RS'), isFalse);
      expect(referencesMatch('6205-2Z', '6205-2RS'), isFalse);
      expect(referencesMatch('HTD 5M-450-15', 'HTD 5M-450'), isFalse);
      expect(referencesMatch('', '6205-2RS'), isFalse);
      expect(referencesMatch('---', '6205-2RS'), isFalse);
    });
  });

  group('quantity validation', () {
    test('accepts whole numbers within available stock', () {
      expect(validateQuantity('3', 8), isNull);
      expect(validateQuantity(' 8 ', 8), isNull);
    });
    test('rejects blank, zero, negative, decimal, exponent, text and excess', () {
      for (final bad in ['', '0', '-1', '1.5', '1e2', 'abc', '9']) {
        expect(validateQuantity(bad, 8), isNotNull, reason: bad);
      }
    });
    test('nothing can be requested when no units are available', () {
      expect(validateQuantity('1', 0), isNotNull);
    });
  });

  group('pickup window', () {
    final today = DateTime(2026, 12, 31, 18, 30);
    test('starts tomorrow and ends 30 days ahead across year boundary', () {
      final (first, last) = pickupWindow(today);
      expect(first, DateTime(2027, 1, 1));
      expect(last, DateTime(2027, 1, 30));
    });
    test('validates inclusive bounds', () {
      expect(validatePickupDate(null, today), isNotNull);
      expect(validatePickupDate(DateTime(2026, 12, 31), today), isNotNull);
      expect(validatePickupDate(DateTime(2027, 1, 1), today), isNull);
      expect(validatePickupDate(DateTime(2027, 1, 30), today), isNull);
      expect(validatePickupDate(DateTime(2027, 1, 31), today), isNotNull);
    });
    test('handles leap day', () {
      final (first, _) = pickupWindow(DateTime(2028, 2, 28));
      expect(first, DateTime(2028, 2, 29));
    });
  });

  test('subtotal uses cents (HW2 task values)', () {
    expect(subtotal(12.50, 3), 37.50);
    expect(subtotal(14.70, 6), 88.20);
    expect(subtotal(0.1, 3), 0.3);
  });
}
