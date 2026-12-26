import 'package:material_ui/material_ui.dart';

import 'app_config.dart';

/// Root widget of both apps: right-to-left, and shows a readable message
/// instead of [home] when the configuration is incomplete.
class BytkTamamApp extends StatelessWidget {
  const BytkTamamApp({
    super.key,
    required this.title,
    required this.config,
    required this.home,
  });

  final String title;
  final AppConfig config;
  final Widget home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: title,
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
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
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('إعدادات التطبيق ناقصة. أضف القيم التالية:'),
              const SizedBox(height: 12),
              for (final key in missingKeys)
                Text(key, textDirection: TextDirection.ltr),
            ],
          ),
        ),
      ),
    );
  }
}
