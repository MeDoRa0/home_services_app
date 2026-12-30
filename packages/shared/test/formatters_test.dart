import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  const arabic = Locale('ar');
  const english = Locale('en');

  test('formats piasters in Arabic', () {
    expect(formatPiasters(15000, arabic), '150 ج.م');
    expect(formatPiasters(15050, arabic), '150.50 ج.م');
    expect(formatPiasters(123456700, arabic), '1,234,567 ج.م');
    expect(formatPiasters(5, arabic), '0.05 ج.م');
    expect(formatPiasters(0, arabic), '0 ج.م');
    expect(formatPiasters(-15050, arabic), '\u200E-150.50 ج.م');
  });

  test('formats piasters in English', () {
    expect(formatPiasters(15000, english), 'EGP 150');
    expect(formatPiasters(0, english), 'EGP 0');
    expect(formatPiasters(-50, english), 'EGP \u200E-0.50');
  });

  test('reads an amount typed in pounds', () {
    expect(tryParsePounds('150'), 15000);
    expect(tryParsePounds(' 150.5 '), 15050);
    expect(tryParsePounds('0.05'), 5);
    expect(tryParsePounds('١٥٠٫٢٥'), 15025);
    expect(tryParsePounds('0'), 0);
    for (final text in ['', 'x', '-1', '1.234', '1,000', '.5', '1234567890']) {
      expect(tryParsePounds(text), isNull, reason: text);
    }
  });

  final winter = DateTime.parse('2026-01-15T10:00:00Z');
  final summer = DateTime.parse('2026-07-15T10:00:00Z');

  test('converts UTC to Cairo time with daylight saving', () {
    expect(toCairoTime(winter).hour, 12);
    expect(toCairoTime(summer).hour, 13);
  });

  test('formats Cairo dates and times with Western digits', () {
    expect(formatCairoDate(summer, arabic), '15 يوليو 2026');
    expect(formatCairoTime(summer, arabic), '1:00 م');
    expect(formatCairoDateTime(summer, arabic), '15 يوليو 2026، 1:00 م');
    expect(formatCairoDate(summer, english), 'Jul 15, 2026');
    expect(formatCairoTime(winter, english), matches(r'^12:00\sPM$'));
  });

  test('uses the Cairo day when it is already tomorrow there', () {
    final lateEvening = DateTime.parse('2026-07-15T22:30:00Z');

    expect(formatCairoDate(lateEvening, english), 'Jul 16, 2026');
  });
}
