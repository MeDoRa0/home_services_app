/// Build-time configuration, passed with `--dart-define-from-file`.
class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabasePublishableKey,
  });

  static const fromEnvironment = AppConfig(
    supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
    supabasePublishableKey: String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  );

  final String supabaseUrl;
  final String supabasePublishableKey;

  /// Throws an [AppConfigException] if a required value is missing.
  void validate() {
    final missingKeys = [
      if (supabaseUrl.isEmpty) 'SUPABASE_URL',
      if (supabasePublishableKey.isEmpty) 'SUPABASE_PUBLISHABLE_KEY',
    ];
    if (missingKeys.isNotEmpty) throw AppConfigException(missingKeys);
  }
}

class AppConfigException implements Exception {
  const AppConfigException(this.missingKeys);

  final List<String> missingKeys;

  @override
  String toString() =>
      'Missing configuration: ${missingKeys.join(', ')}. '
      'Pass them with --dart-define-from-file=env.json.';
}
