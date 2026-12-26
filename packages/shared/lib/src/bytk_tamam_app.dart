import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app_config.dart';
import 'l10n/locale_controller.dart';
import 'l10n/shared_localizations.dart';
import 'theme/app_theme.dart';

/// Root widget of both apps: applies the brand theme and the chosen language,
/// and shows a readable message instead of [home] when the configuration is
/// incomplete.
class BytkTamamApp extends ConsumerWidget {
  const BytkTamamApp({
    super.key,
    required this.brand,
    required this.title,
    required this.config,
    required this.home,
  });

  final AppBrand brand;
  final String title;
  final AppConfig config;
  final Widget home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: title,
      // The debug ribbon would cover the language toggle.
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(brand),
      locale: ref.watch(localeProvider),
      supportedLocales: SharedLocalizations.supportedLocales,
      localizationsDelegates: SharedLocalizations.localizationsDelegates,
      home: _homeOrConfigError(),
    );
  }

  Widget _homeOrConfigError() {
    try {
      config.validate();
      return home;
    } on AppConfigException catch (error) {
      return _ConfigErrorScreen(missingKeys: error.missingKeys);
    }
  }
}

class _ConfigErrorScreen extends StatelessWidget {
  const _ConfigErrorScreen({required this.missingKeys});

  final List<String> missingKeys;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                SharedLocalizations.of(context).configMissing,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              for (final key in missingKeys)
                Text(key, textDirection: TextDirection.ltr),
            ],
          ),
        ),
      ),
    );
  }
}
