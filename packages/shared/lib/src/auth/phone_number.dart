import '../utils/digits.dart';

final _separators = RegExp(r'[\s-]');
final _egyptianMobile = RegExp(r'^(?:\+20|0020|20|0)(1[0125]\d{8})$');

/// The E.164 form (`+201012345678`) of an Egyptian mobile number as people
/// type it, or null if [input] is not one.
String? parseEgyptianMobile(String input) {
  final compact = toLatinDigits(input).replaceAll(_separators, '');
  final match = _egyptianMobile.firstMatch(compact);
  return match == null ? null : '+20${match[1]}';
}
