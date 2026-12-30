import 'dart:async';

import 'package:customer_app/src/l10n/customer_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared/shared.dart';

import 'helpers/test_app.dart';

const _locale = Locale('ar');
const _karim = 'كريم محمود';

RequestDetails _request({
  RequestStatus status = RequestStatus.booked,
  DateTime? renewalDeadline,
}) => RequestDetails(
  request: ServiceRequest(
    id: 'r1',
    customerId: 'user-1',
    categoryId: 'category-1',
    description: 'حنفية المطبخ',
    areaId: 'area-1',
    windowStart: DateTime.utc(2026, 3, 1, 12),
    windowEnd: DateTime.utc(2026, 3, 1, 15),
    status: status,
    renewalDeadline: renewalDeadline,
    createdAt: DateTime.utc(2026, 3, 1, 8),
  ),
  customerName: 'منى',
  address: home.address,
);

Booking _booking(
  BookingStatus status, {
  int feePiasters = 5000,
  DateTime? completionRequestedAt,
  bool? customerSaidDone,
  BookingSide? cancelledBy,
  String? cancelReason,
}) => Booking(
  id: 'b1',
  requestId: 'r1',
  negotiationId: 'n1',
  categoryId: 'category-1',
  areaId: 'area-1',
  providerId: 'provider-1',
  customerName: 'منى',
  providerName: _karim,
  terms: Terms(
    pricePiasters: 50000,
    arrivalAt: DateTime.utc(2026, 3, 1, 13),
    depositPiasters: 0,
  ),
  cancellationFeePiasters: feePiasters,
  paymentMethod: PaymentMethod.cash,
  status: status,
  completionRequestedAt: completionRequestedAt,
  customerSaidDone: customerSaidDone,
  cancelledBy: cancelledBy,
  cancelReason: cancelReason,
);

void main() {
  late TestApp app;

  setUp(() {
    app = TestApp();
    app.requests.requests.add(_request());
    app.bookings.bookings.add(_booking(BookingStatus.confirmed));
  });

  /// Changes the booking like the server or the provider does.
  void setBooking(Booking booking) {
    app.bookings.bookings[0] = booking;
    app.bookings.notifyChange();
  }

  void setRequest(RequestDetails request) {
    app.requests.requests[0] = request;
    app.requests.notifyChange();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openRequest(WidgetTester tester) async {
    // Tall enough for a list to build all of its items.
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(600, 2400);
    addTearDown(tester.view.reset);
    await app.pump(tester);
    await tester.pumpAndSettle();
    await openTab(tester, ar.tabRequests);
    if (find.text('حنفية المطبخ').evaluate().isEmpty) {
      await tap(tester, find.text(ar.requestsPast));
    }
    await tap(tester, find.text('حنفية المطبخ'));
  }

  Future<void> openBooking(WidgetTester tester) async {
    await openRequest(tester);
    final follow = find.widgetWithText(AppButton, ar.bookingFollow);
    await tap(
      tester,
      follow.evaluate().isEmpty ? find.text(ar.bookingDetails) : follow,
    );
    expect(find.text(ar.bookingTitle), findsOneWidget);
  }

  TimelineStepState stateOf(WidgetTester tester, String title) => tester
      .widget<StatusTimeline>(find.byType(StatusTimeline))
      .steps
      .singleWhere((step) => step.title == title)
      .state;

  group('following', () {
    testWidgets('every step of the provider appears without a refresh', (
      tester,
    ) async {
      await openRequest(tester);
      expect(find.text(ar.bookingWith(_karim)), findsOneWidget);
      expect(find.text(ar.offersTitle), findsNothing);
      setBooking(_booking(BookingStatus.onTheWay));
      await tester.pumpAndSettle();
      expect(find.text(ar.bookingOnTheWay), findsOneWidget);

      await tap(tester, find.widgetWithText(AppButton, ar.bookingFollow));
      expect(find.text(_karim), findsOneWidget);
      expect(find.text(formatPiasters(50000, _locale)), findsOneWidget);
      expect(find.text(ar.bookingPaymentValue(ar.paymentCash)), findsOneWidget);
      expect(stateOf(tester, ar.bookingConfirmed), TimelineStepState.done);
      expect(stateOf(tester, ar.bookingOnTheWay), TimelineStepState.current);
      expect(stateOf(tester, ar.bookingArrived), TimelineStepState.upcoming);

      setBooking(_booking(BookingStatus.inProgress));
      await tester.pumpAndSettle();
      expect(stateOf(tester, ar.bookingArrived), TimelineStepState.done);
      expect(stateOf(tester, ar.bookingInProgress), TimelineStepState.current);

      setBooking(_booking(BookingStatus.completed));
      await tester.pumpAndSettle();
      expect(stateOf(tester, ar.bookingCompleted), TimelineStepState.done);
    });

    testWidgets('a failed load can be retried', (tester) async {
      app.bookings.failure = const DataFailure.noConnection();
      await openRequest(tester);
      expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
      app.bookings.failure = null;
      await tap(tester, find.text(sharedAr.retry));
      expect(find.text(ar.bookingWith(_karim)), findsOneWidget);
    });

    for (final status in BookingStatus.values) {
      final canCancel = status.index <= BookingStatus.inProgress.index;
      final hasChat = status.index <= BookingStatus.awaitingConfirmation.index;
      testWidgets('${status.name} ${canCancel ? 'can' : 'cannot'} be cancelled '
          'and ${hasChat ? 'has a' : 'has no'} chat', (tester) async {
        app.bookings.bookings[0] = _booking(
          status,
          cancelledBy: status == BookingStatus.cancelled
              ? BookingSide.customer
              : null,
        );
        await openBooking(tester);
        expect(
          find.text(ar.bookingCancel),
          canCancel ? findsOneWidget : findsNothing,
        );
        expect(
          find.text(ar.bookingChat),
          hasChat ? findsOneWidget : findsNothing,
        );
        expect(
          find.text(ar.arrivalCodeShow),
          status == BookingStatus.onTheWay ? findsOneWidget : findsNothing,
        );
        expect(
          find.text(ar.completionQuestion),
          status == BookingStatus.awaitingConfirmation
              ? findsOneWidget
              : findsNothing,
        );
      });
    }

    testWidgets('the chat closes with the booking, also on its own screen', (
      tester,
    ) async {
      app.negotiations.negotiations.add(
        Negotiation(
          id: 'n1',
          requestId: 'r1',
          offerId: 'o1',
          providerId: 'provider-1',
          customerName: 'منى',
          providerName: _karim,
          status: NegotiationStatus.confirmed,
          cancellationFeePiasters: 5000,
          proposals: [
            Proposal(
              version: 1,
              isMine: false,
              terms: _booking(BookingStatus.confirmed).terms,
              createdAt: DateTime.utc(2026, 3, 1, 9),
            ),
          ],
        ),
      );
      app.chat.receive('أنا في الطريق');
      await openBooking(tester);
      await tap(tester, find.text(ar.bookingChat));
      expect(find.text('أنا في الطريق'), findsOneWidget);

      setBooking(_booking(BookingStatus.completed));
      await tester.pumpAndSettle();
      expect(find.byType(ChatView), findsNothing);
      expect(find.text(ar.negotiationChat), findsNothing);
      expect(find.byType(ProposalCard), findsOneWidget);
    });
  });

  group('the arrival code', () {
    Future<void> openCode(WidgetTester tester) async {
      app.bookings.bookings[0] = _booking(BookingStatus.onTheWay);
      await openBooking(tester);
      await tap(tester, find.text(ar.arrivalCodeShow));
      expect(find.text(ar.arrivalCodeTitle), findsOneWidget);
    }

    void setCode(String code) => app.bookings.arrivalCode = ArrivalCode(
      code: code,
      // Like a phone whose clock is far ahead of the server.
      expiresAt: DateTime.utc(2020),
    );

    Future<void> wait(WidgetTester tester, Duration duration) async {
      app.now = app.now.add(duration);
      await tester.pump(duration);
      await tester.pumpAndSettle();
    }

    testWidgets('is a QR and a text, and renews before it expires', (
      tester,
    ) async {
      setCode('12345678');
      await openCode(tester);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('1234 5678'), findsOneWidget);
      expect(find.text(ar.arrivalCodeRenews('1:45')), findsOneWidget);

      setCode('00004321');
      await wait(tester, const Duration(seconds: 65));
      expect(find.text('1234 5678'), findsOneWidget);
      expect(find.text(ar.arrivalCodeRenews('0:40')), findsOneWidget);
      await wait(tester, const Duration(seconds: 40));
      expect(find.text('0000 4321'), findsOneWidget);
      expect(find.text(ar.arrivalCodeRenews('1:45')), findsOneWidget);
    });

    testWidgets('that cannot be renewed is hidden, and can be retried', (
      tester,
    ) async {
      setCode('12345678');
      await openCode(tester);
      app.bookings.failure = const DataFailure.noConnection();
      await wait(tester, const Duration(seconds: 105));
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
      app.bookings.failure = null;
      await tap(tester, find.text(sharedAr.retry));
      expect(find.byType(QrImageView), findsOneWidget);
    });

    testWidgets('gives way to the arrival', (tester) async {
      await openCode(tester);
      setBooking(_booking(BookingStatus.arrived));
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text(ar.bookingArrived), findsOneWidget);
      await tap(tester, find.text(ar.backToBooking));
      expect(find.text(ar.bookingTitle), findsOneWidget);
      expect(find.text(ar.arrivalCodeShow), findsNothing);
    });
  });

  group('the completion', () {
    /// The provider finished 20 minutes ago.
    Booking waiting({bool? customerSaidDone}) => _booking(
      BookingStatus.awaitingConfirmation,
      completionRequestedAt: app.now.subtract(const Duration(minutes: 20)),
      customerSaidDone: customerSaidDone,
    );

    testWidgets('yes completes the booking', (tester) async {
      app.bookings.bookings[0] = waiting();
      await openBooking(tester);
      app.bookings.pending = Completer();
      await tester.tap(find.text(ar.completionYes));
      await tester.pump();
      for (final button in tester.widgetList<AppButton>(
        find.descendant(
          of: find.ancestor(
            of: find.text(ar.completionQuestion),
            matching: find.byType(AppCard),
          ),
          matching: find.byType(AppButton),
        ),
      )) {
        expect(button.onPressed == null || button.isLoading, isTrue);
      }
      app.bookings.pending!.complete();
      await tester.pumpAndSettle();
      expect(app.bookings.bookings[0].status, BookingStatus.completed);
      expect(find.text(ar.completionQuestion), findsNothing);
      expect(stateOf(tester, ar.bookingCompleted), TimelineStepState.done);
    });

    testWidgets('no is told, and the countdown goes on', (tester) async {
      app.bookings.bookings[0] = waiting();
      await openBooking(tester);
      expect(find.text(ar.completionTimeLeft('40:00')), findsOneWidget);
      expect(find.text(ar.completionNotDoneHint), findsOneWidget);
      await tap(tester, find.text(ar.completionNo));
      expect(app.bookings.bookings[0].customerSaidDone, isFalse);
      expect(find.text(ar.completionNotDoneSent), findsOneWidget);
      expect(find.text(ar.completionNo), findsNothing);

      app.now = app.now.add(const Duration(minutes: 39, seconds: 55));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(ar.completionTimeLeft('0:05')), findsOneWidget);
      app.now = app.now.add(const Duration(minutes: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(ar.completionClosing), findsOneWidget);
      await tap(tester, find.text(ar.completionYes));
      expect(app.bookings.bookings[0].status, BookingStatus.completed);
    });

    testWidgets('a slow phone clock never shows more than the hour', (
      tester,
    ) async {
      app.bookings.bookings[0] = _booking(
        BookingStatus.awaitingConfirmation,
        completionRequestedAt: app.now.add(const Duration(minutes: 10)),
      );
      await openBooking(tester);
      expect(find.text(ar.completionTimeLeft('60:00')), findsOneWidget);
    });

    testWidgets('an answer that is too late shows the new status', (
      tester,
    ) async {
      app.bookings.bookings[0] = waiting();
      await openBooking(tester);
      app.bookings.bookings[0] = _booking(BookingStatus.inProgress);
      await tap(tester, find.text(ar.completionYes));
      expect(find.text(sharedAr.errorInvalidTransition), findsOneWidget);
      expect(stateOf(tester, ar.bookingInProgress), TimelineStepState.current);
    });
  });

  group('cancelling', () {
    final fee = ar.bookingCancelFee(formatPiasters(5000, _locale));

    testWidgets('is free until the provider arrives', (tester) async {
      app.bookings.bookings[0] = _booking(BookingStatus.onTheWay);
      await openBooking(tester);
      await tap(tester, find.text(ar.bookingCancel));
      expect(find.text(ar.bookingCancelReason), findsOneWidget);
      expect(find.text(ar.bookingCancelFree), findsOneWidget);

      // The provider arrives while the sheet is open.
      setBooking(_booking(BookingStatus.arrived));
      await tester.pumpAndSettle();
      expect(find.text(ar.bookingCancelFree), findsNothing);
      expect(find.text(fee), findsOneWidget);

      await tap(tester, find.text(ar.cancelReasonOther));
      await tester.enterText(field(ar.requestCancelNote), 'سافرت');
      await tap(tester, find.text(ar.requestCancelConfirm));
      final booking = app.bookings.bookings[0];
      expect(booking.cancelReason, CustomerCancelReason.other.code);
      expect(app.bookings.cancelNote, 'سافرت');
      expect(find.text(ar.bookingCancelledByCustomer), findsOneWidget);
      expect(find.text(ar.bookingCancel), findsNothing);
      expect(find.text(ar.bookingChat), findsNothing);
    });

    testWidgets('says nothing about a fee when there is none', (tester) async {
      app.bookings.bookings[0] = _booking(
        BookingStatus.arrived,
        feePiasters: 0,
      );
      await openBooking(tester);
      await tap(tester, find.text(ar.bookingCancel));
      expect(find.text(ar.bookingCancelFree), findsNothing);
      expect(find.text(ar.requestCancelConfirm), findsOneWidget);
    });

    testWidgets('that comes too late is explained in the sheet', (
      tester,
    ) async {
      await openBooking(tester);
      await tap(tester, find.text(ar.bookingCancel));
      await tap(tester, find.text(ar.cancelReasonProblemSolved));
      app.bookings.bookings[0] = _booking(BookingStatus.awaitingConfirmation);
      await tap(tester, find.text(ar.requestCancelConfirm));
      expect(find.text(sharedAr.errorInvalidTransition), findsOneWidget);
    });

    testWidgets('by the provider goes back to the open request', (
      tester,
    ) async {
      await openBooking(tester);
      setBooking(
        _booking(
          BookingStatus.cancelled,
          cancelledBy: BookingSide.provider,
          cancelReason: ProviderCancelReason.other.code,
        ),
      );
      setRequest(
        _request(
          status: RequestStatus.open,
          renewalDeadline: app.now.add(const Duration(hours: 24)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(ar.bookingCancelledByProvider), findsOneWidget);
      await tap(tester, find.text(ar.backToRequest));
      expect(find.text(ar.requestStatusOpen), findsOneWidget);
      expect(find.text(ar.requestOpenHint), findsOneWidget);
      // The window is still ahead, so there is nothing to choose.
      expect(find.text(ar.newTimeTitle), findsNothing);
    });

    testWidgets('because of an absent customer says so', (tester) async {
      app.requests.requests[0] = _request(status: RequestStatus.cancelled);
      app.bookings.bookings[0] = _booking(
        BookingStatus.cancelled,
        cancelledBy: BookingSide.provider,
        cancelReason: ProviderCancelReason.customerAbsent.code,
      );
      await openBooking(tester);
      expect(find.text(ar.bookingCancelledAbsent), findsOneWidget);
    });
  });

  group('a new time', () {
    /// The window is over, and the deadline is in 5 hours.
    void setOver({Duration deadlineIn = const Duration(hours: 5)}) {
      app.now = DateTime.utc(2026, 3, 1, 15);
      app.bookings.bookings.clear();
      app.requests.requests[0] = _request(
        status: RequestStatus.open,
        renewalDeadline: app.now.add(deadlineIn),
      );
    }

    testWidgets('sends the request to providers again', (tester) async {
      setOver();
      await openRequest(tester);
      expect(find.text(ar.newTimeTitle), findsOneWidget);
      expect(
        find.text(
          ar.newTimeHint(
            formatCairoDateTime(DateTime.utc(2026, 3, 1, 20), _locale),
          ),
        ),
        findsOneWidget,
      );
      expect(find.text(ar.requestOpenHint), findsNothing);

      // 17:00 in Cairo, so the next whole hour is 18:00.
      await tap(tester, find.text(ar.newTimeSend));
      final request = app.requests.requests[0].request;
      expect(request.windowStart, DateTime.utc(2026, 3, 1, 16));
      expect(request.windowEnd, DateTime.utc(2026, 3, 1, 18));
      expect(find.text(ar.newTimeSent), findsOneWidget);
      expect(find.text(ar.newTimeTitle), findsNothing);
      expect(find.text(ar.requestOpenHint), findsOneWidget);
    });

    testWidgets('that has passed on the open screen is not sent', (
      tester,
    ) async {
      setOver();
      await openRequest(tester);
      app.now = DateTime.utc(2026, 3, 1, 18);
      await tap(tester, find.text(ar.newTimeSend));
      expect(find.text(ar.requestWindowOver), findsOneWidget);
      expect(
        app.requests.requests[0].request.windowEnd,
        DateTime.utc(2026, 3, 1, 15),
      );
    });

    testWidgets('cannot be chosen after the deadline', (tester) async {
      setOver(deadlineIn: Duration.zero);
      await openRequest(tester);
      expect(find.text(ar.newTimeTitle), findsNothing);
    });
  });

  for (final (type, text) in [
    (
      NotificationType.bookingStatusChanged,
      sharedAr.notificationBookingStatusChanged,
    ),
    (
      NotificationType.completionRequested,
      sharedAr.notificationCompletionRequested,
    ),
    (NotificationType.bookingCancelled, sharedAr.notificationBookingCancelled),
  ]) {
    testWidgets('the notification ${type.name} opens the booking above its '
        'request', (tester) async {
      app.notifications.receive(
        AppNotification(
          id: 'x1',
          audience: NotificationAudience.customer,
          type: type,
          data: const {'request_id': 'r1', 'booking_id': 'b1'},
          createdAt: app.now,
        ),
      );
      await app.pump(tester);
      await tester.pumpAndSettle();
      await openTab(tester, ar.tabNotifications);
      await tap(tester, find.text(text));
      expect(find.text(ar.bookingTitle), findsOneWidget);
      await tap(tester, find.byType(BackButton));
      expect(find.text(ar.requestDetailsTitle), findsOneWidget);
      await tap(tester, find.byType(BackButton));
      expect(find.text(text), findsOneWidget);
    });
  }

  for (final locale in SharedLocalizations.supportedLocales) {
    testWidgets('every step fits a small phone in $locale', (tester) async {
      useSmallPhone(tester);
      final l10n = lookupCustomerLocalizations(locale);
      Future<void> scrollTo(String label) async {
        await tester.scrollUntilVisible(
          find.text(label),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
      }

      Future<void> scrollToTop() async {
        await tester.drag(find.byType(ListView).last, const Offset(0, 3000));
        await tester.pumpAndSettle();
      }

      await app.pump(tester, locale: locale);
      await tester.pumpAndSettle();
      await openTab(tester, l10n.tabRequests);
      await tap(tester, find.text('حنفية المطبخ'));
      await scrollTo(l10n.bookingFollow);
      await tapInForm(tester, find.text(l10n.bookingFollow));

      setBooking(_booking(BookingStatus.onTheWay));
      await tester.pumpAndSettle();
      await scrollTo(l10n.arrivalCodeShow);
      await tapInForm(tester, find.text(l10n.arrivalCodeShow));
      expect(find.byType(QrImageView), findsOneWidget);
      setBooking(
        _booking(
          BookingStatus.awaitingConfirmation,
          completionRequestedAt: app.now,
        ),
      );
      await tester.pumpAndSettle();
      await tapInForm(tester, find.text(l10n.backToBooking));
      await scrollToTop();
      await scrollTo(l10n.completionNo);
      await tapInForm(tester, find.text(l10n.completionNo));

      setBooking(_booking(BookingStatus.arrived));
      await tester.pumpAndSettle();
      await scrollTo(l10n.bookingCancel);
      await tapInForm(tester, find.text(l10n.bookingCancel));
      await tapInForm(tester, find.text(l10n.cancelReasonFoundFaster));
      await tapInForm(tester, find.text(l10n.requestCancelConfirm));
      await scrollToTop();
      await scrollTo(l10n.backToRequest);

      app.now = DateTime.utc(2026, 3, 1, 16);
      setRequest(
        _request(
          status: RequestStatus.open,
          renewalDeadline: DateTime.utc(2026, 3, 1, 20),
        ),
      );
      await tapInForm(tester, find.text(l10n.backToRequest));
      await scrollTo(l10n.newTimeSend);
      await tapInForm(tester, find.text(l10n.newTimeSend));
      // The message waits for the one of the cancellation to go away.
      expect(app.requests.requests[0].request.renewalDeadline, isNull);
      expect(find.text(l10n.newTimeTitle), findsNothing);
    });
  }
}
