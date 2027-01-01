import 'dart:async';

import 'package:customer_app/main.dart';
import 'package:customer_app/src/home/categories.dart';
import 'package:customer_app/src/l10n/customer_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import 'helpers/test_app.dart';

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  group('login', () {
    testWidgets('the demo account opens home, also after signing out', (
      tester,
    ) async {
      app.auth.isSignedIn = false;
      await app.pump(tester);
      expect(find.text(ar.appName), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.text(sharedAr.tryDemo));
      await tester.pumpAndSettle();
      final greeting = find.text(ar.homeGreeting('منى'));
      expect(greeting, findsOneWidget);
      expect(Directionality.of(tester.element(greeting)), TextDirection.rtl);

      await openTab(tester, ar.tabAccount);
      await tester.tap(find.text(sharedAr.signOut));
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // The next account must not see the previous profile or tab.
      app.profiles.profile = const Profile(id: 'user-2', fullName: 'علي');
      await tester.tap(find.text(sharedAr.tryDemo));
      await tester.pumpAndSettle();
      expect(find.text(ar.homeGreeting('علي')), findsOneWidget);
    });

    for (final language in ['ar', 'en']) {
      testWidgets('the app is called bytktmam in $language', (tester) async {
        app.auth.isSignedIn = false;
        await app.pump(tester, locale: Locale(language));
        expect(find.text('bytktmam'), findsOneWidget);
        expect(tester.widget<Title>(find.byType(Title)).title, 'bytktmam');
      });
    }

    testWidgets('a saved session opens home without the login screen', (
      tester,
    ) async {
      await app.pump(tester);
      expect(find.byType(SignInScreen), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text(ar.homeGreeting('منى')), findsOneWidget);
    });
  });

  group('name', () {
    testWidgets('is asked for once, before the tabs', (tester) async {
      app.profiles.profile = null;
      await app.pump(tester);
      await tester.pumpAndSettle();
      expect(find.text(ar.nameTitle), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.text(ar.nameContinue));
      await tester.pumpAndSettle();
      expect(find.text(ar.nameRequired), findsOneWidget);
      expect(app.profiles.profile, isNull);

      app.profiles.failure = const DataFailure.noConnection();
      await tester.enterText(find.byType(TextField), ' سارة ');
      await tester.tap(find.text(ar.nameContinue));
      await tester.pumpAndSettle();
      expect(find.text(sharedAr.errorNoConnection), findsOneWidget);

      app.profiles.failure = null;
      await tester.tap(find.text(ar.nameContinue));
      await tester.pumpAndSettle();
      expect(app.profiles.profile?.fullName, 'سارة');
      expect(find.text(ar.homeGreeting('سارة')), findsOneWidget);
    });

    testWidgets('cannot be sent twice while it is being saved', (tester) async {
      app.profiles.profile = null;
      await app.pump(tester);
      await tester.pumpAndSettle();

      app.profiles.pending = Completer();
      await tester.enterText(find.byType(TextField), 'سارة');
      await tester.tap(find.text(ar.nameContinue));
      await tester.pump();
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);

      app.profiles.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.text(ar.homeGreeting('سارة')), findsOneWidget);
    });

    testWidgets('can be changed from the account tab', (tester) async {
      await app.pump(tester);
      await tester.pumpAndSettle();
      await openTab(tester, ar.tabAccount);
      expect(find.text('+201000000001'), findsOneWidget);

      await tester.tap(find.byTooltip(ar.nameEditTitle));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'منى'), 'منى علي');
      await tester.tap(find.text(ar.nameSave));
      await tester.pumpAndSettle();
      expect(find.text(ar.nameSave), findsNothing);
      expect(find.text('منى علي'), findsOneWidget);
    });

    testWidgets('a failed profile load can be retried or signed out of', (
      tester,
    ) async {
      app.profiles.failure = const DataFailure.noConnection();
      await app.pump(tester);
      await tester.pumpAndSettle();
      expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
      expect(find.byType(SignOutButton), findsOneWidget);

      app.profiles
        ..failure = null
        ..pending = Completer();
      await tester.tap(find.text(sharedAr.retry));
      await tester.pump();
      expect(find.byType(LoadingView), findsOneWidget);

      app.profiles.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.text(ar.homeGreeting('منى')), findsOneWidget);
    });
  });

  group('home', () {
    testWidgets('loads the categories, and retries after an error', (
      tester,
    ) async {
      app.catalog.pending = Completer();
      await app.pump(tester);
      await tester.pump();
      expect(find.byType(LoadingView), findsOneWidget);
      expect(find.text(ar.requestService), findsOneWidget);

      app.catalog.failure = const DataFailure();
      app.catalog.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.text(sharedAr.errorGeneric), findsOneWidget);

      app.catalog.failure = null;
      await tester.tap(find.text(sharedAr.retry));
      await tester.pumpAndSettle();
      expect(find.text('سباكة'), findsOneWidget);
      expect(find.byIcon(Icons.plumbing), findsOneWidget);
    });

    testWidgets('says when there are no categories', (tester) async {
      app.catalog.categories = [];
      await app.pump(tester);
      await tester.pumpAndSettle();
      expect(find.text(ar.categoriesEmpty), findsOneWidget);
    });

    testWidgets('the request button opens a screen that back closes', (
      tester,
    ) async {
      await app.pump(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(ar.requestService));
      await tester.pumpAndSettle();
      expect(find.text(ar.newRequestTitle), findsOneWidget);

      // The Android back button.
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.text(ar.newRequestTitle), findsNothing);
      expect(find.text(ar.requestService), findsOneWidget);
    });

    test('an unknown icon name gets the general icon', () {
      expect(categoryIcon('new-service'), Icons.home_repair_service);
    });
  });

  for (final locale in SharedLocalizations.supportedLocales) {
    testWidgets('every tab fits a small phone with large text in $locale', (
      tester,
    ) async {
      useSmallPhone(tester);
      final l10n = lookupCustomerLocalizations(locale);
      await app.pump(tester, locale: locale);
      await tester.pumpAndSettle();
      expect(find.text(plumbing.nameIn(locale)), findsOneWidget);

      await openTab(tester, l10n.tabRequests);
      expect(find.text(l10n.requestsEmpty), findsOneWidget);
      await openTab(tester, l10n.tabNotifications);
      expect(
        find.text(lookupSharedLocalizations(locale).notificationsEmpty),
        findsOneWidget,
      );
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
