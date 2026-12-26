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

  test('has a demo account only when both its phone and the code are set', () {
    AppConfig config({String customerPhone = '', String otp = ''}) => AppConfig(
      supabaseUrl: 'url',
      supabasePublishableKey: 'key',
      demoCustomerPhone: customerPhone,
      demoOtp: otp,
    );

    final complete = config(customerPhone: '+201000000001', otp: '123456');
    expect(complete.demoCustomer?.phone, '+201000000001');
    expect(complete.demoCustomer?.code, '123456');
    expect(complete.demoProvider, isNull);
    expect(config(customerPhone: '+201000000001').demoCustomer, isNull);
    expect(config(otp: '123456').demoCustomer, isNull);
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
