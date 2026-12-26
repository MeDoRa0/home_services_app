import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  Future<void> startApp(WidgetTester tester) async {
    final savedLocale = await loadSavedLocale();
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [localeProvider.overrideWithBuild((_, _) => savedLocale)],
        child: const BytkTamamApp(
          brand: AppBrand.customer,
          title: 'Test',
          config: AppConfig(supabaseUrl: 'url', supabasePublishableKey: 'key'),
          home: Scaffold(
            body: Column(children: [LanguageToggle(), TextField()]),
          ),
        ),
      ),
    );
  }

  TextDirection direction(WidgetTester tester) =>
      Directionality.of(tester.element(find.byType(LanguageToggle)));

  testWidgets('starts in Arabic with Arabic Material texts', (tester) async {
    await startApp(tester);

    expect(tester.takeException(), isNull);
    expect(direction(tester), TextDirection.rtl);
    expect(
      MaterialLocalizations.of(tester.element(find.byType(TextField))),
      isA<MaterialLocalizationAr>(),
    );
  });

  testWidgets('the toggle switches language and direction, and is remembered', (
    tester,
  ) async {
    await startApp(tester);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('العربية'), findsOneWidget);
    expect(direction(tester), TextDirection.ltr);

    await startApp(tester);
    expect(find.text('العربية'), findsOneWidget);
    expect(direction(tester), TextDirection.ltr);
  });

  test('an unknown saved language falls back to Arabic', () async {
    await SharedPreferencesAsync().setString('language', 'fr');

    expect(await loadSavedLocale(), const Locale('ar'));
  });
}
