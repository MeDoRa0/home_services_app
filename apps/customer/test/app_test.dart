import 'package:customer_app/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  testWidgets('shows the app name right-to-left', (tester) async {
    await tester.pumpWidget(
      const CustomerApp(
        config: AppConfig(
          supabaseUrl: 'https://example.supabase.co',
          supabasePublishableKey: 'key',
        ),
      ),
    );

    final name = find.text('بيتك تمام');
    expect(name, findsOneWidget);
    expect(Directionality.of(tester.element(name)), TextDirection.rtl);
  });

  testWidgets('names the missing configuration values', (tester) async {
    await tester.pumpWidget(
      const CustomerApp(
        config: AppConfig(supabaseUrl: '', supabasePublishableKey: ''),
      ),
    );

    expect(find.text('SUPABASE_URL'), findsOneWidget);
    expect(find.text('SUPABASE_PUBLISHABLE_KEY'), findsOneWidget);
  });
}
