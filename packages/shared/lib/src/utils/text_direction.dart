import 'dart:ui';

import 'package:intl/intl.dart' show Bidi;

final _letter = RegExp(r'\p{L}', unicode: true);

/// The direction of a [text] that a user wrote, from its first letter, so its
/// punctuation is on the right side in either language of the app. Null for a
/// text without letters, which follows the app.
TextDirection? directionOf(String text) => switch (_letter.stringMatch(text)) {
  null => null,
  final letter when Bidi.startsWithRtl(letter) => TextDirection.rtl,
  _ => TextDirection.ltr,
};
