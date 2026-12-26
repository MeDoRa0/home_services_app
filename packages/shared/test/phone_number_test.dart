import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  for (final input in [
    '01012345678',
    '+201012345678',
    '00201012345678',
    '201012345678',
    '010 1234 5678',
    '+20 101-234-5678',
    ' 01012345678 ',
    '٠١٠١٢٣٤٥٦٧٨',
    '+٢٠ ١٠١٢٣٤٥٦٧٨',
  ]) {
    test('parses "$input"', () {
      expect(parseEgyptianMobile(input), '+201012345678');
    });
  }

  test('accepts every Egyptian mobile prefix', () {
    for (final prefix in ['010', '011', '012', '015']) {
      expect(parseEgyptianMobile('${prefix}12345678'), '+2${prefix}12345678');
    }
  });

  for (final input in [
    '',
    'abc',
    '1012345678',
    '0101234567',
    '010123456789',
    '01312345678',
    '0223456789',
    '+966501234567',
    '+2001012345678',
    '01012345678x',
  ]) {
    test('rejects "$input"', () {
      expect(parseEgyptianMobile(input), isNull);
    });
  }
}
