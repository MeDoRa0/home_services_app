import 'dart:ui';

import '../l10n/shared_localizations.dart';

final _thousands = RegExp(r'\B(?=(\d{3})+$)');

/// Formats integer piasters (100 piasters = 1 EGP), for example `1,234.50 ج.م`
/// or `EGP 1,234.50`. Decimals appear only when they are not zero.
String formatPiasters(int piasters, Locale locale) {
  final absolute = piasters.abs();
  final pounds = '${absolute ~/ 100}'.replaceAll(_thousands, ',');
  final remainder = absolute % 100;
  final decimals = remainder == 0
      ? ''
      : '.${remainder.toString().padLeft(2, '0')}';
  // The left-to-right mark keeps the minus sign before the number in
  // right-to-left text.
  final sign = piasters < 0 ? '\u200E-' : '';
  return lookupSharedLocalizations(locale).price('$sign$pounds$decimals');
}
