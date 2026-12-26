final _arabicIndicDigit = RegExp('[٠-٩]');

/// Replaces Arabic-Indic digits (`٠` to `٩`) with `0` to `9`.
String toLatinDigits(String text) => text.replaceAllMapped(
  _arabicIndicDigit,
  (match) => '${match[0]!.codeUnitAt(0) - '٠'.codeUnitAt(0)}',
);
