import 'dart:async';

import 'package:customer_app/src/l10n/customer_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import 'helpers/test_app.dart';

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  Future<void> openAddresses(WidgetTester tester) async {
    await app.pump(tester);
    await tester.pumpAndSettle();
    await openTab(tester, ar.tabAccount);
    await tester.tap(find.text(ar.addressesTitle));
    await tester.pumpAndSettle();
  }

  /// Opens the menu of the address with [label] and chooses [action].
  Future<void> choose(WidgetTester tester, String label, String action) async {
    await tester.tap(
      find.descendant(
        of: find.ancestor(of: find.text(label), matching: find.byType(AppCard)),
        matching: find.byIcon(Icons.adaptive.more),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  testWidgets('the first address is added and becomes the default', (
    tester,
  ) async {
    await openAddresses(tester);
    expect(find.text(ar.addressesEmpty), findsOneWidget);
    await tester.tap(find.text(ar.addressAdd));
    await tester.pumpAndSettle();

    await tapInForm(tester, find.text(ar.addressSave));
    for (final message in [
      ar.addressLabelRequired,
      ar.addressAreaRequired,
      ar.addressStreetRequired,
      ar.addressBuildingRequired,
    ]) {
      expect(find.text(message), findsOneWidget, reason: message);
    }

    await tester.enterText(field(ar.addressLabel), 'المنزل');
    await tapInForm(tester, find.text(ar.addressArea));
    await tester.tap(find.text('المعادي').last);
    await tester.pumpAndSettle();
    await tester.enterText(field(ar.addressStreet), 'شارع 9');
    await tester.enterText(field(ar.addressBuilding), '12');
    await tapInForm(tester, find.text(ar.addressSave));

    expect(find.text('المعادي، شارع 9، عمارة 12'), findsOneWidget);
    expect(find.text(ar.addressDefault), findsOneWidget);
  });

  testWidgets('an address is changed with its old values filled in', (
    tester,
  ) async {
    app.addresses.addresses.addAll([home, office]);
    await openAddresses(tester);
    await choose(tester, office.label, ar.addressEdit);
    expect(find.text('الشغل'), findsOneWidget);
    expect(find.text('الزمالك'), findsOneWidget);

    await tester.enterText(field(ar.addressFloor), '7');
    await tapInForm(tester, find.text(ar.addressSave));
    expect(
      find.text('الزمالك، شارع 26 يوليو، عمارة 5، الدور 7'),
      findsOneWidget,
    );
    expect(app.addresses.addresses.last.isDefault, isFalse);
  });

  testWidgets('another address becomes the default', (tester) async {
    app.addresses.addresses.addAll([home, office]);
    await openAddresses(tester);
    await choose(tester, office.label, ar.addressMakeDefault);
    expect(find.text(ar.addressDefault), findsOneWidget);
    expect(app.addresses.addresses.last.isDefault, isTrue);
  });

  testWidgets('deleting asks first', (tester) async {
    app.addresses.addresses.addAll([home, office]);
    await openAddresses(tester);
    await choose(tester, office.label, ar.addressDelete);
    await tester.tap(find.text(ar.keep));
    await tester.pumpAndSettle();
    expect(app.addresses.addresses, hasLength(2));

    await choose(tester, office.label, ar.addressDelete);
    await tester.tap(find.text(ar.addressDelete));
    await tester.pumpAndSettle();
    expect(find.text(office.label), findsNothing);
    expect(app.addresses.addresses, [home]);
  });

  testWidgets('a failed change is explained, and saving happens once', (
    tester,
  ) async {
    app.addresses.addresses.add(home);
    await openAddresses(tester);
    await choose(tester, home.label, ar.addressEdit);

    app.addresses.pending = Completer();
    final save = find.text(ar.addressSave);
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pump();
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);

    app.addresses.failure = const DataFailure.noConnection();
    app.addresses.pending!.complete();
    await tester.pumpAndSettle();
    expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
    expect(save, findsOneWidget);
  });

  testWidgets('a closed area must be chosen again', (tester) async {
    app.catalog.areas = [zamalek];
    app.addresses.addresses.add(home);
    await openAddresses(tester);
    await choose(tester, home.label, ar.addressEdit);
    await tapInForm(tester, find.text(ar.addressSave));
    expect(find.text(ar.addressAreaRequired), findsOneWidget);
  });

  for (final locale in SharedLocalizations.supportedLocales) {
    testWidgets('the list and the form fit a small phone in $locale', (
      tester,
    ) async {
      useSmallPhone(tester);
      app.addresses.addresses.addAll([home, office]);
      final l10n = lookupCustomerLocalizations(locale);
      await app.pump(tester, locale: locale);
      await tester.pumpAndSettle();
      await openTab(tester, l10n.tabAccount);
      await tapInForm(tester, find.text(l10n.addressesTitle));
      expect(find.text(home.label), findsOneWidget);
      await tapInForm(tester, find.text(l10n.addressAdd));
      await tapInForm(tester, find.text(l10n.addressSave));
      expect(find.text(l10n.addressLabelRequired), findsOneWidget);
    });
  }

  testWidgets(
    'the notifications tab counts, opens, and leads to a new request',
    (tester) async {
      app.notifications.receive(
        AppNotification(
          id: 'n1',
          audience: NotificationAudience.customer,
          type: NotificationType.requestExpiredNoOffers,
          createdAt: DateTime.utc(2026, 3),
        ),
      );
      await app.pump(tester);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(Badge), matching: find.text('1')),
        findsOneWidget,
      );
      await openTab(tester, ar.tabNotifications);
      await tester.tap(find.text(sharedAr.notificationRequestExpiredNoOffers));
      await tester.pumpAndSettle();
      expect(find.text(ar.newRequestTitle), findsOneWidget);
      expect(app.notifications.notifications.single.isRead, isTrue);
    },
  );
}
