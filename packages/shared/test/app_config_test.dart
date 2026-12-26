import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  test('accepts a complete configuration', () {
    const config = AppConfig(
      supabaseUrl: 'https://example.supabase.co',
      supabasePublishableKey: 'key',
    );

    expect(config.validate, returnsNormally);
  });

  test('names every missing Supabase value', () {
    const config = AppConfig(supabaseUrl: '', supabasePublishableKey: '');

    expect(
      config.validate,
      throwsA(
        isA<AppConfigException>().having(
          (error) => error.toString(),
          'message',
          allOf(contains('SUPABASE_URL'), contains('SUPABASE_PUBLISHABLE_KEY')),
        ),
      ),
    );
  });
}
