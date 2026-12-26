/// Build-time configuration, passed with `--dart-define-from-file`.
class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabasePublishableKey,
    this.demoCustomerPhone = '',
    this.demoProviderPhone = '',
    this.demoOtp = '',
  });

  static const fromEnvironment = AppConfig(
    supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
    supabasePublishableKey: String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
    demoCustomerPhone: String.fromEnvironment('DEMO_CUSTOMER_PHONE'),
    demoProviderPhone: String.fromEnvironment('DEMO_PROVIDER_PHONE'),
    demoOtp: String.fromEnvironment('DEMO_OTP'),
  );

  final String supabaseUrl;
  final String supabasePublishableKey;
  final String demoCustomerPhone;
  final String demoProviderPhone;
  final String demoOtp;

  DemoAccount? get demoCustomer => _demoAccount(demoCustomerPhone);

  DemoAccount? get demoProvider => _demoAccount(demoProviderPhone);

  DemoAccount? _demoAccount(String phone) => phone.isEmpty || demoOtp.isEmpty
      ? null
      : DemoAccount(phone: phone, code: demoOtp);

  List<String> get missingKeys => [
    if (supabaseUrl.isEmpty) 'SUPABASE_URL',
    if (supabasePublishableKey.isEmpty) 'SUPABASE_PUBLISHABLE_KEY',
  ];

  /// Throws an [AppConfigException] if a required value is missing.
  void validate() {
    final missingKeys = this.missingKeys;
    if (missingKeys.isNotEmpty) throw AppConfigException(missingKeys);
  }
}

/// A public account that anyone may use to try the app.
class DemoAccount {
  const DemoAccount({required this.phone, required this.code});

  final String phone;
  final String code;
}

class AppConfigException implements Exception {
  const AppConfigException(this.missingKeys);

  final List<String> missingKeys;

  @override
  String toString() =>
      'Missing configuration: ${missingKeys.join(', ')}. '
      'Pass them with --dart-define-from-file=env.json.';
}
