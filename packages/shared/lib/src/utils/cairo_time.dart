import 'dart:ui';

import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_10y.dart';
import 'package:timezone/timezone.dart';

import '../l10n/shared_localizations.dart';

final _cairo = () {
  initializeTimeZones();
  return getLocation('Africa/Cairo');
}();

DateTime toCairoTime(DateTime utc) => TZDateTime.from(utc, _cairo);

/// The UTC time of a clock time in Cairo. Hour 24 is midnight after [day].
DateTime fromCairoTime(int year, int month, int day, int hour) =>
    TZDateTime(_cairo, year, month, day, hour).toUtc();

String formatCairoDate(DateTime utc, Locale locale) =>
    _format(utc, locale, DateFormat.YEAR_ABBR_MONTH_DAY);

String formatCairoTime(DateTime utc, Locale locale) =>
    _format(utc, locale, DateFormat.HOUR_MINUTE);

String formatCairoDateTime(DateTime utc, Locale locale) =>
    lookupSharedLocalizations(
      locale,
    ).dateWithTime(formatCairoDate(utc, locale), formatCairoTime(utc, locale));

String _format(DateTime utc, Locale locale, String skeleton) {
  // Synchronous despite its Future, and does nothing after the first call.
  initializeDateFormatting();
  final format = DateFormat(skeleton, locale.languageCode)
    ..useNativeDigits = false;
  return format.format(toCairoTime(utc));
}
