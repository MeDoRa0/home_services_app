import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'shared_localizations.dart';

const _arabic = Locale('ar');
const _english = Locale('en');
const _languageKey = 'language';

/// The app language. `main()` overrides the first value with
/// [loadSavedLocale], so the app never starts in the wrong language.
final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() => _arabic;

  Future<void> toggle() async {
    state = state == _arabic ? _english : _arabic;
    await SharedPreferencesAsync().setString(_languageKey, state.languageCode);
  }
}

/// Arabic when nothing, or an unsupported language, is saved.
Future<Locale> loadSavedLocale() async {
  final saved = await SharedPreferencesAsync().getString(_languageKey);
  return SharedLocalizations.supportedLocales.firstWhere(
    (locale) => locale.languageCode == saved,
    orElse: () => _arabic,
  );
}
