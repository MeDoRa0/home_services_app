import 'dart:async';

import 'package:customer_app/src/l10n/customer_localizations.dart';
import 'package:customer_app/src/reviews/review_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import 'helpers/test_app.dart';

const _locale = Locale('ar');

final _request = RequestDetails(
  request: ServiceRequest(
    id: 'r1',
    customerId: 'user-1',
    categoryId: 'category-1',
    description: 'حنفية المطبخ',
    areaId: 'area-1',
    windowStart: DateTime.utc(2026, 3, 1, 12),
    windowEnd: DateTime.utc(2026, 3, 1, 15),
    status: RequestStatus.completed,
    createdAt: DateTime.utc(2026, 3, 1, 8),
  ),
  customerName: 'منى',
  address: home.address,
);

final _booking = Booking(
  id: 'b1',
  requestId: 'r1',
  negotiationId: 'n1',
  categoryId: 'category-1',
  areaId: 'area-1',
  providerId: 'provider-1',
  customerName: 'منى',
  providerName: 'كريم محمود',
  terms: Terms(
    pricePiasters: 50000,
    arrivalAt: DateTime.utc(2026, 3, 1, 13),
    depositPiasters: 0,
  ),
  cancellationFeePiasters: 5000,
  paymentMethod: PaymentMethod.cash,
  status: BookingStatus.completed,
);

const _provider = ProviderDetails(
  id: 'provider-1',
  fullName: 'كريم محمود',
  bio: 'خبرة 10 سنوات',
  categories: [plumbing],
  areas: [maadi],
  rating: 4,
  reviewsCount: 2,
  completedCount: 3,
);

Review _review(String id, {int overall = 4, String? comment, String? reply}) =>
    Review(
      id: id,
      bookingId: id == 'own' ? 'b1' : 'booking-$id',
      providerId: 'provider-1',
      ratings: ReviewRatings(
        overall: overall,
        quality: 5,
        punctuality: 3,
        professionalism: 2,
      ),
      comment: comment,
      reply: reply,
      createdAt: DateTime.utc(2026, 2, 20, 12),
    );

void main() {
  late TestApp app;

  setUp(() {
    app = TestApp();
    app.requests.requests.add(_request);
    app.bookings.bookings.add(_booking);
    app.directory.providers = [_provider];
  });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  void useTallScreen(WidgetTester tester) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(600, 2400);
    addTearDown(tester.view.reset);
  }

  Future<void> openBooking(WidgetTester tester) async {
    useTallScreen(tester);
    await app.pump(tester);
    await tester.pumpAndSettle();
    await openTab(tester, ar.tabRequests);
    await tap(tester, find.text(ar.requestsPast));
    await tap(tester, find.text('حنفية المطبخ'));
    await tap(tester, find.text(ar.bookingDetails));
  }

  Future<void> openForm(WidgetTester tester) async {
    await openBooking(tester);
    await tap(tester, find.text(ar.reviewWrite));
    expect(find.text(ar.reviewTitle), findsOneWidget);
  }

  /// The field number [index], from the top.
  Future<void> giveStars(WidgetTester tester, int index, int stars) =>
      tapInForm(
        tester,
        find
            .descendant(
              of: find.byType(StarRating).at(index),
              matching: find.byType(InkResponse),
            )
            .at(stars - 1),
      );

  AppButton sendButton(WidgetTester tester) =>
      tester.widget(find.widgetWithText(AppButton, ar.reviewSend));

  group('writing a review', () {
    testWidgets('needs every item, and then replaces the question', (
      tester,
    ) async {
      await openForm(tester);
      expect(find.text(ar.reviewFinal), findsOneWidget);
      for (final (index, stars) in [5, 4, 3].indexed) {
        await giveStars(tester, index, stars);
        expect(sendButton(tester).onPressed, isNull);
      }
      await giveStars(tester, 3, 1);
      await tester.enterText(field(ar.reviewComment), 'شغل ممتاز');
      await tap(tester, find.text(ar.reviewSend));

      final sent = app.reviews.reviews.single;
      expect(sent.bookingId, 'b1');
      expect(sent.ratings.overall, 5);
      expect(sent.ratings.quality, 4);
      expect(sent.ratings.punctuality, 3);
      expect(sent.ratings.professionalism, 1);
      expect(sent.comment, 'شغل ممتاز');
      expect(find.text(ar.bookingTitle), findsOneWidget);
      expect(find.text(ar.reviewSent), findsOneWidget);
      expect(find.text(ar.reviewOwn), findsOneWidget);
      expect(find.text('شغل ممتاز'), findsOneWidget);
      expect(find.text(ar.reviewWrite), findsNothing);
    });

    testWidgets('is sent once, and the stars wait with it', (tester) async {
      await openForm(tester);
      for (var index = 0; index < 4; index++) {
        await giveStars(tester, index, 4);
      }
      app.reviews.pending = Completer();
      await tester.tap(find.text(ar.reviewSend));
      await tester.pump();
      expect(sendButton(tester).isLoading, isTrue);
      await tester.tap(find.byType(InkResponse).first, warnIfMissed: false);
      await tester.pump();
      expect(tester.widget<StarRating>(find.byType(StarRating).first).value, 4);
      app.reviews.pending!.complete();
      app.reviews.pending = null;
      await tester.pumpAndSettle();
      expect(app.reviews.reviews, hasLength(1));
    });

    testWidgets('can be tried again without typing it again', (tester) async {
      await openForm(tester);
      for (var index = 0; index < 4; index++) {
        await giveStars(tester, index, 5);
      }
      await tester.enterText(field(ar.reviewComment), 'تمام');
      app.reviews.failure = const DataFailure.noConnection();
      await tap(tester, find.text(ar.reviewSend));
      expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
      expect(find.text(ar.reviewTitle), findsOneWidget);

      app.reviews.failure = null;
      await tap(tester, find.text(ar.reviewSend));
      expect(app.reviews.reviews.single.comment, 'تمام');
      expect(find.text(ar.reviewOwn), findsOneWidget);
    });

    testWidgets('that was already sent shows the first one', (tester) async {
      await openForm(tester);
      for (var index = 0; index < 4; index++) {
        await giveStars(tester, index, 1);
      }
      app.reviews.reviews.add(_review('own', comment: 'الأول'));
      await tap(tester, find.text(ar.reviewSend));
      expect(find.text(sharedAr.errorAlreadyReviewed), findsOneWidget);
      expect(find.text(ar.bookingTitle), findsOneWidget);
      expect(find.text('الأول'), findsOneWidget);
      expect(app.reviews.reviews, hasLength(1));
    });
  });

  testWidgets('a reviewed booking shows the review and the reply', (
    tester,
  ) async {
    app.reviews.reviews.add(_review('own', reply: 'شكرًا لحضرتك'));
    await openBooking(tester);
    expect(find.text(ar.reviewWrite), findsNothing);
    expect(find.text(ar.reviewReply), findsOneWidget);
    expect(find.text('شكرًا لحضرتك'), findsOneWidget);
  });

  testWidgets('a failed load of the review keeps the booking', (tester) async {
    app.reviews.failure = const DataFailure.noConnection();
    await openBooking(tester);
    expect(find.text(ar.reviewWrite), findsNothing);
    expect(find.byType(StatusTimeline), findsOneWidget);
    app.reviews.failure = null;
    await tap(tester, find.text(sharedAr.retry));
    expect(find.text(ar.reviewWrite), findsOneWidget);
  });

  group('the page of a provider', () {
    Future<void> openProvider(WidgetTester tester) async {
      useTallScreen(tester);
      await app.pump(tester);
      await tester.pumpAndSettle();
      await tap(tester, find.text(ar.directoryTitle));
      await tap(tester, find.text(_provider.fullName));
    }

    testWidgets('lists the reviews and replies, newest first', (tester) async {
      app.reviews.reviews.addAll([
        _review('new', overall: 3, comment: 'Late, but good.'),
        _review('old', overall: 5, reply: 'تحت أمرك'),
      ]);
      await openProvider(tester);
      final cards = tester.widgetList<ReviewCard>(find.byType(ReviewCard));
      expect([for (final card in cards) card.review.id], ['new', 'old']);
      expect(
        tester.getSize(find.byType(ReviewCard).first).width,
        tester.getSize(find.byType(ReviewCard).last).width,
      );
      expect(
        find.text(ar.reviewStars(ar.reviewPunctuality, 3)),
        findsNWidgets(2),
      );
      expect(
        find.text(formatCairoDate(DateTime.utc(2026, 2, 20, 12), _locale)),
        findsNWidgets(2),
      );
      // Each text keeps the direction of its own language.
      expect(
        tester.widget<Text>(find.text('Late, but good.')).textDirection,
        TextDirection.ltr,
      );
      expect(find.text('تحت أمرك'), findsOneWidget);
      expect(find.text(ar.reviewReply), findsOneWidget);
    });

    testWidgets('says when there is no review, and can retry', (tester) async {
      app.reviews.failure = const DataFailure.noConnection();
      await openProvider(tester);
      expect(find.text(_provider.bio), findsOneWidget);
      app.reviews.failure = null;
      await tap(tester, find.text(sharedAr.retry));
      expect(find.text(ar.providerReviews(0)), findsOneWidget);
    });
  });

  for (final locale in SharedLocalizations.supportedLocales) {
    testWidgets('the form and the reviews fit a small phone in $locale', (
      tester,
    ) async {
      useSmallPhone(tester);
      final l10n = lookupCustomerLocalizations(locale);
      Future<void> scrollTo(Finder finder) async {
        await tester.scrollUntilVisible(
          finder,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
      }

      await app.pump(tester, locale: locale);
      await tester.pumpAndSettle();
      await openTab(tester, l10n.tabRequests);
      await tap(tester, find.text(l10n.requestsPast));
      await tap(tester, find.text('حنفية المطبخ'));
      await scrollTo(find.text(l10n.bookingDetails));
      await tapInForm(tester, find.text(l10n.bookingDetails));
      await scrollTo(find.text(l10n.reviewWrite));
      await tapInForm(tester, find.text(l10n.reviewWrite));
      for (var index = 0; index < 4; index++) {
        await giveStars(tester, index, 5);
      }
      await tester.enterText(field(l10n.reviewComment), 'تعليق طويل ' * 20);
      await tapInForm(tester, find.text(l10n.reviewSend));
      app.reviews.reviews[0] = _review(
        'own',
        comment: 'تعليق طويل ' * 20,
        reply: 'رد طويل ' * 20,
      );

      await tester.drag(find.byType(ListView).last, const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tapInForm(tester, find.text(_provider.fullName));
      await scrollTo(find.text(l10n.reviewReply));
    });
  }
}
