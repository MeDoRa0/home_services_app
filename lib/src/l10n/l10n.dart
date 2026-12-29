import 'package:flutter/widgets.dart';

import 'customer_localizations.dart';

extension CustomerL10n on BuildContext {
  /// The texts of this app in the current language. The shared `BytkTamamApp`
  /// registers only its own delegates, so these are looked up by locale.
  CustomerLocalizations get l10n =>
      lookupCustomerLocalizations(Localizations.localeOf(this));
}
