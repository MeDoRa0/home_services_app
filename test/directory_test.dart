import 'package:customer_app/src/l10n/customer_localizations.dart';
import 'package:customer_app/src/widgets/photo_grid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import 'helpers/test_app.dart';

const _painting = ServiceCategory(
  id: 'category-2',
  nameAr: 'نقاشة',
  nameEn: 'Painting',
  icon: 'painting',
);
const _newcomer = ProviderDetails(
  id: 'provider-1',
  fullName: 'أحمد حسن',
  bio: 'سباك في المعادي',
  categories: [plumbing],
  areas: [maadi],
  isNew: true,
);
const _veteran = ProviderDetails(
  id: 'provider-2',
  fullName: 'سامي فؤاد',
  bio: 'خبرة 10 سنوات',
  categories: [plumbing, _painting],
  areas: [maadi, zamalek],
  rating: 4.5,
  reviewsCount: 12,
  completedCount: 3,
  portfolio: [PortfolioImage(id: 'image-1', path: 'provider-2/1.jpg')],
);

void main() {
  late TestApp app;
  setUp(() {
    app = TestApp();
    app.catalog.categories = [plumbing, _painting];
    app.directory.providers = [_newcomer, _veteran];
  });

  Future<void> openDirectory(WidgetTester tester) async {
    await app.pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text(ar.directoryTitle));
    await tester.pumpAndSettle();
  }

  Finder chip(String label) => find.widgetWithText(ChoiceChip, label);

  testWidgets('providers are filtered by category', (tester) async {
    await openDirectory(tester);
    expect(find.text(_newcomer.fullName), findsOneWidget);
    expect(find.text(_veteran.fullName), findsOneWidget);

    await tester.tap(chip('نقاشة'));
    await tester.pumpAndSettle();
    expect(find.text(_newcomer.fullName), findsNothing);
    expect(find.text(_veteran.fullName), findsOneWidget);

    await tester.tap(chip(ar.directoryAll));
    await tester.pumpAndSettle();
    expect(find.text(_newcomer.fullName), findsOneWidget);
  });

  testWidgets('a new provider has a badge instead of a rating', (tester) async {
    app.directory.providers = [_newcomer];
    await openDirectory(tester);
    expect(find.text(ar.providerNew), findsOneWidget);
    expect(find.byType(StarRating), findsNothing);
  });

  testWidgets('the profile shows the work, and no way to book', (tester) async {
    await openDirectory(tester);
    await tester.tap(find.text(_veteran.fullName));
    await tester.pumpAndSettle();
    expect(find.text(ar.providerTitle), findsOneWidget);
    expect(tester.widget<StarRating>(find.byType(StarRating)).value, 4.5);
    expect(find.text('12 تقييمًا'), findsOneWidget);
    expect(find.text('3 طلبات مكتملة'), findsOneWidget);
    expect(find.text(ar.providerNew), findsNothing);
    expect(find.text('الزمالك، المعادي'), findsOneWidget);
    expect(tester.widget<PhotoGrid>(find.byType(PhotoGrid)).urls, [
      'https://example.com/provider-2/1.jpg',
    ]);
    expect(find.byType(AppButton), findsNothing);
  });

  testWidgets('says when there are no providers or no photos', (tester) async {
    app.directory.providers = [_newcomer];
    await openDirectory(tester);
    await tester.tap(chip('نقاشة'));
    await tester.pumpAndSettle();
    expect(find.text(ar.directoryEmpty), findsOneWidget);

    await tester.tap(chip('سباكة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_newcomer.fullName));
    await tester.pumpAndSettle();
    expect(find.text(ar.providerPortfolioEmpty), findsOneWidget);
  });

  testWidgets('a failed list and a failed profile can be retried', (
    tester,
  ) async {
    app.directory.failure = const DataFailure.noConnection();
    await openDirectory(tester);
    expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
    app.directory.failure = null;
    await tester.tap(find.text(sharedAr.retry));
    await tester.pumpAndSettle();

    app.directory.failure = const DataFailure.noConnection();
    await tester.tap(find.text(_newcomer.fullName));
    await tester.pumpAndSettle();
    expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
    app.directory.failure = null;
    await tester.tap(find.text(sharedAr.retry));
    await tester.pumpAndSettle();
    expect(find.text(_newcomer.bio), findsOneWidget);
  });

  for (final locale in SharedLocalizations.supportedLocales) {
    testWidgets('the list and profile fit a small phone in $locale', (
      tester,
    ) async {
      useSmallPhone(tester);
      final l10n = lookupCustomerLocalizations(locale);
      app.directory.providers = [_veteran];
      await app.pump(tester, locale: locale);
      await tester.pumpAndSettle();
      await tapInForm(tester, find.text(l10n.directoryTitle));
      await tester.tap(find.text(_veteran.fullName));
      await tester.pumpAndSettle();
      expect(find.text(l10n.providerTitle), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(find.byType(PhotoGrid), findsOneWidget);
    });
  }
}
