import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

// Section 2.5 of tasks/00_FOUNDATION.md.
const _codes = [
  'NOT_AUTHENTICATED',
  'FORBIDDEN',
  'NOT_FOUND',
  'INVALID_INPUT',
  'INVALID_TRANSITION',
  'PROVIDER_NOT_VERIFIED',
  'PROVIDER_BLOCKED',
  'REQUEST_NOT_OPEN',
  'OFFER_EXISTS',
  'NEGOTIATION_ACTIVE',
  'NOT_YOUR_TURN',
  'TERMS_CHANGED',
  'NOT_AGREED',
  'ARRIVAL_PASSED',
  'OUTSIDE_WINDOW',
  'PROVIDER_TIME_CONFLICT',
  'CODE_INVALID',
  'CODE_EXPIRED',
  'TOO_EARLY',
  'CHAT_CLOSED',
  'ALREADY_REVIEWED',
  'ALREADY_REPLIED',
  'LIMIT_REACHED',
];

void main() {
  for (final locale in SharedLocalizations.supportedLocales) {
    final l10n = lookupSharedLocalizations(locale);

    test('every code has its own message in $locale', () {
      final messages = {for (final code in _codes) errorMessage(l10n, code)};

      expect(messages, hasLength(23));
      expect(messages, isNot(contains(l10n.errorGeneric)));
    });

    test('null and unknown codes give the generic message in $locale', () {
      expect(errorMessage(l10n, null), l10n.errorGeneric);
      expect(errorMessage(l10n, 'SOMETHING_NEW'), l10n.errorGeneric);
    });
  }
}
