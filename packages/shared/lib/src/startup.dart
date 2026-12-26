import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';
import 'l10n/locale_controller.dart';

/// Prepares what both apps need, then runs [app].
Future<void> runBytkTamamApp({
  required AppConfig config,
  required Widget app,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  // With missing values the app shows the missing-configuration screen.
  if (config.missingKeys.isEmpty) {
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabasePublishableKey,
      // The SDK's debug log prints server errors, which may hold user data.
      debug: false,
    );
  }
  final savedLocale = await loadSavedLocale();
  runApp(
    ProviderScope(
      overrides: [localeProvider.overrideWithBuild((_, _) => savedLocale)],
      child: app,
    ),
  );
}
