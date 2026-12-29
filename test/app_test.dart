import 'dart:async';

import 'package:customer_app/main.dart';
import 'package:customer_app/src/home/categories.dart';
import 'package:customer_app/src/l10n/customer_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'package:shared/testing.dart';

final _ar = lookupCustomerLocalizations(const Locale('ar'));
final _sharedAr = lookupSharedLocalizations(const Locale('ar'));

const _plumbing = ServiceCategory(
  id: 'category-1',
  nameAr: 'سباكة',
  nameEn: 'Plumbing',
  icon: 'plumbing',
);

void main() {
  late FakeAuthRepository auth;
  late FakeProfileRepository profiles;
  late FakeCatalogRepository catalog;

  setUp(() {
    auth = FakeAuthRepository(
      accounts: {'+201000000001': '123456'},
      isSignedIn: true,
    );
    profiles = FakeProfileRepository(
      profile: const Profile(
        id: 'user-1',
        fullName: 'منى',
        phone: '201000000001',
      ),
    );
    catalog = FakeCatalogRepository(categories: [_plumbing]);
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          profileRepositoryProvider.overrideWithValue(profiles),
          catalogRepositoryProvider.overrideWithValue(catalog),
          localeProvider.overrideWithBuild((_, _) => locale),
        ],
        child: const CustomerApp(
          config: AppConfig(
            supabaseUrl: 'https://example.supabase.co',
            supabasePublishableKey: 'key',
            demoCustomerPhone: '+201000000001',
            demoProviderPhone: '+201000000002',
            demoOtp: '123456',
          ),
        ),
      ),
    );
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('login', () {
    testWidgets('the demo account opens home, also after signing out', (
      tester,
    ) async {
      auth.isSignedIn = false;
      await pumpApp(tester);
      expect(find.text(appName), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.text(_sharedAr.tryDemo));
      await tester.pumpAndSettle();
      final greeting = find.text(_ar.homeGreeting('منى'));
      expect(greeting, findsOneWidget);
      expect(Directionality.of(tester.element(greeting)), TextDirection.rtl);

      await openTab(tester, _ar.tabAccount);
      await tester.tap(find.text(_sharedAr.signOut));
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // The next account must not see the previous profile or tab.
      profiles.profile = const Profile(id: 'user-2', fullName: 'علي');
      await tester.tap(find.text(_sharedAr.tryDemo));
      await tester.pumpAndSettle();
      expect(find.text(_ar.homeGreeting('علي')), findsOneWidget);
    });

    testWidgets('a saved session opens home without the login screen', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(find.byType(SignInScreen), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text(_ar.homeGreeting('منى')), findsOneWidget);
    });
  });

  group('name', () {
    testWidgets('is asked for once, before the tabs', (tester) async {
      profiles.profile = null;
      await pumpApp(tester);
      await tester.pumpAndSettle();
      expect(find.text(_ar.nameTitle), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.text(_ar.nameContinue));
      await tester.pumpAndSettle();
      expect(find.text(_ar.nameRequired), findsOneWidget);
      expect(profiles.profile, isNull);

      profiles.failure = const DataFailure.noConnection();
      await tester.enterText(find.byType(TextField), ' سارة ');
      await tester.tap(find.text(_ar.nameContinue));
      await tester.pumpAndSettle();
      expect(find.text(_sharedAr.errorNoConnection), findsOneWidget);

      profiles.failure = null;
      await tester.tap(find.text(_ar.nameContinue));
      await tester.pumpAndSettle();
      expect(profiles.profile?.fullName, 'سارة');
      expect(find.text(_ar.homeGreeting('سارة')), findsOneWidget);
    });

    testWidgets('cannot be sent twice while it is being saved', (tester) async {
      profiles.profile = null;
      await pumpApp(tester);
      await tester.pumpAndSettle();

      profiles.pending = Completer();
      await tester.enterText(find.byType(TextField), 'سارة');
      await tester.tap(find.text(_ar.nameContinue));
      await tester.pump();
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);

      profiles.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.text(_ar.homeGreeting('سارة')), findsOneWidget);
    });

    testWidgets('can be changed from the account tab', (tester) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      await openTab(tester, _ar.tabAccount);
      expect(find.text('+201000000001'), findsOneWidget);

      await tester.tap(find.byTooltip(_ar.nameEditTitle));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'منى'), 'منى علي');
      await tester.tap(find.text(_ar.nameSave));
      await tester.pumpAndSettle();
      expect(find.text(_ar.nameSave), findsNothing);
      expect(find.text('منى علي'), findsOneWidget);
    });

    testWidgets('a failed profile load can be retried or signed out of', (
      tester,
    ) async {
      profiles.failure = const DataFailure.noConnection();
      await pumpApp(tester);
      await tester.pumpAndSettle();
      expect(find.text(_sharedAr.errorNoConnection), findsOneWidget);
      expect(find.byType(SignOutButton), findsOneWidget);

      profiles
        ..failure = null
        ..pending = Completer();
      await tester.tap(find.text(_sharedAr.retry));
      await tester.pump();
      expect(find.byType(LoadingView), findsOneWidget);

      profiles.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.text(_ar.homeGreeting('منى')), findsOneWidget);
    });
  });

  group('home', () {
    testWidgets('loads the categories, and retries after an error', (
      tester,
    ) async {
      catalog.pending = Completer();
      await pumpApp(tester);
      await tester.pump();
      expect(find.byType(LoadingView), findsOneWidget);
      expect(find.text(_ar.requestService), findsOneWidget);

      catalog.failure = const DataFailure();
      catalog.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.text(_sharedAr.errorGeneric), findsOneWidget);

      catalog.failure = null;
      await tester.tap(find.text(_sharedAr.retry));
      await tester.pumpAndSettle();
      expect(find.text('سباكة'), findsOneWidget);
      expect(find.byIcon(Icons.plumbing), findsOneWidget);
    });

    testWidgets('says when there are no categories', (tester) async {
      catalog.categories = [];
      await pumpApp(tester);
      await tester.pumpAndSettle();
      expect(find.text(_ar.categoriesEmpty), findsOneWidget);
    });

    testWidgets('the request button opens a screen that back closes', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(_ar.requestService));
      await tester.pumpAndSettle();
      expect(find.text(_ar.newRequestTitle), findsOneWidget);

      // The Android back button.
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.text(_ar.newRequestTitle), findsNothing);
      expect(find.text(_ar.requestService), findsOneWidget);
    });

    test('an unknown icon name gets the general icon', () {
      expect(categoryIcon('new-service'), Icons.home_repair_service);
    });
  });

  for (final locale in SharedLocalizations.supportedLocales) {
    testWidgets('every tab fits a small phone with large text in $locale', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(360, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      final l10n = lookupCustomerLocalizations(locale);
      await pumpApp(tester, locale: locale);
      await tester.pumpAndSettle();
      expect(find.text(_plumbing.nameIn(locale)), findsOneWidget);

      await openTab(tester, l10n.tabRequests);
      expect(find.text(l10n.requestsEmpty), findsOneWidget);
      await openTab(tester, l10n.tabNotifications);
      expect(find.text(l10n.notificationsEmpty), findsOneWidget);
      await openTab(tester, l10n.tabAccount);
      expect(find.text(l10n.language), findsOneWidget);
    });
  }

  testWidgets('names the missing configuration values', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: CustomerApp(
          config: AppConfig(supabaseUrl: '', supabasePublishableKey: ''),
        ),
      ),
    );

    expect(find.text('SUPABASE_URL'), findsOneWidget);
    expect(find.text('SUPABASE_PUBLISHABLE_KEY'), findsOneWidget);
  });
}
