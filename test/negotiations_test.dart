import 'dart:async';
import 'dart:typed_data';

import 'package:customer_app/src/l10n/customer_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'package:shared/testing.dart';

import 'helpers/test_app.dart';

const _locale = Locale('ar');
const _karim = 'كريم محمود';
const _samy = 'سامي فؤاد';

final _request = RequestDetails(
  request: ServiceRequest(
    id: 'r1',
    customerId: 'user-1',
    categoryId: 'category-1',
    description: 'حنفية المطبخ',
    areaId: 'area-1',
    windowStart: DateTime.utc(2026, 3, 1, 12),
    windowEnd: DateTime.utc(2026, 3, 1, 15),
    createdAt: DateTime.utc(2026, 3, 1, 8),
  ),
  customerName: 'منى',
  address: home.address,
);

Terms _terms(int pounds, {int hour = 13, int deposit = 0}) => Terms(
  pricePiasters: pounds * 100,
  arrivalAt: DateTime.utc(2026, 3, 1, hour),
  depositPiasters: deposit * 100,
);

ReceivedOffer _offer(String id, String name, Terms terms) => ReceivedOffer(
  id: id,
  terms: terms,
  cancellationFeePiasters: 5000,
  createdAt: DateTime.utc(2026, 3, 1, 9),
  providerId: 'provider-$id',
  providerName: name,
  isNew: true,
);

Proposal _proposal(int version, Terms terms, {bool isMine = false}) => Proposal(
  version: version,
  isMine: isMine,
  terms: terms,
  createdAt: DateTime.utc(2026, 3, 1, 9, version),
);

Negotiation _negotiation(
  ReceivedOffer offer, {
  NegotiationStatus status = NegotiationStatus.ended,
  List<Proposal> later = const [],
}) => Negotiation(
  id: 'n-${offer.id}',
  requestId: 'r1',
  offerId: offer.id,
  providerId: offer.providerId,
  customerName: 'منى',
  providerName: offer.providerName,
  status: status,
  cancellationFeePiasters: offer.cancellationFeePiasters,
  proposals: [_proposal(1, offer.terms), ...later],
);

/// The provider got another booking, so nothing can be accepted.
class _BusyProvider extends FakeNegotiationRepository {
  _BusyProvider({super.negotiations});

  @override
  Future<void> accept(String id, int version) async =>
      throw const DataFailure('PROVIDER_TIME_CONFLICT');
}

void main() {
  late TestApp app;
  final karim = _offer('o1', _karim, _terms(500, deposit: 100));
  final samy = _offer('o2', _samy, _terms(400, hour: 14));

  setUp(() {
    app = TestApp();
    app.requests.requests.add(_request);
    app.offers.received['r1'] = [karim, samy];
    app.negotiations.negotiations.addAll([
      _negotiation(karim),
      _negotiation(samy),
    ]);
    app.bookings.bookings.add(
      Booking(
        id: 'b1',
        requestId: 'r1',
        negotiationId: 'n-o1',
        categoryId: 'category-1',
        areaId: 'area-1',
        providerId: karim.providerId,
        customerName: 'منى',
        providerName: _karim,
        terms: karim.terms,
        cancellationFeePiasters: 5000,
        paymentMethod: PaymentMethod.cash,
      ),
    );
  });

  /// Puts a negotiation with Karim in place of the ended one.
  void setNegotiation(
    NegotiationStatus status, {
    List<Proposal> later = const [],
  }) {
    app.negotiations.negotiations[0] = _negotiation(
      karim,
      status: status,
      later: later,
    );
    app.negotiations.notifyChange();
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
    await tester.tap(find.text('حنفية المطبخ'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder inOffer(String name, String button) => find.descendant(
    of: find.ancestor(of: find.text(name), matching: find.byType(AppCard)),
    matching: find.widgetWithText(AppButton, button),
  );

  bool isEnabled(WidgetTester tester, String label) =>
      tester
          .widget<AppButton>(find.widgetWithText(AppButton, label))
          .onPressed !=
      null;

  final feeAgreement = ar.bookingFeeAgreement(formatPiasters(5000, _locale));

  /// Chooses cash and agrees to the fee.
  Future<void> fillConfirmation(WidgetTester tester) async {
    await tap(tester, find.text(ar.paymentCash));
    await tap(tester, find.text(feeAgreement));
  }

  void expectRequestScreen() {
    expect(find.text(ar.requestDetailsTitle), findsOneWidget);
    expect(find.text(ar.bookingConfirmTitle), findsNothing);
    expect(find.text(ar.negotiationTitle), findsNothing);
  }

  group('the offers', () {
    testWidgets('a new one appears without a refresh', (tester) async {
      app.offers.received['r1'] = [];
      await openRequest(tester);
      expect(find.text(ar.requestOpenHint), findsOneWidget);
      expect(find.text(ar.offersTitle), findsNothing);

      app.offers.received['r1'] = [karim];
      app.offers.notifyChange();
      await tester.pumpAndSettle();
      expect(find.text(_karim), findsOneWidget);
      expect(find.text(formatPiasters(50000, _locale)), findsOneWidget);
      expect(find.text(formatPiasters(10000, _locale)), findsOneWidget);
      expect(find.text(formatPiasters(5000, _locale)), findsOneWidget);
      expect(find.text(ar.providerNew), findsOneWidget);
      expect(find.text(ar.requestOpenHint), findsNothing);
    });

    testWidgets('start with the oldest, and sort by price or arrival', (
      tester,
    ) async {
      final early = _offer('o3', 'أحمد حسن', _terms(450, hour: 12));
      app.offers.received['r1'] = [karim, samy, early];
      await openRequest(tester);
      List<String> names() => [
        for (final text in tester.widgetList<Text>(find.byType(Text)))
          if ([_karim, _samy, 'أحمد حسن'].contains(text.data)) text.data!,
      ];
      expect(names(), [_karim, _samy, 'أحمد حسن']);
      await tap(tester, find.text(ar.offersCheapest));
      expect(names(), [_samy, 'أحمد حسن', _karim]);
      await tap(tester, find.text(ar.offersEarliest));
      expect(names(), ['أحمد حسن', _karim, _samy]);
    });

    testWidgets('a failed load can be retried', (tester) async {
      app.offers.failure = const DataFailure.noConnection();
      await openRequest(tester);
      expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
      app.offers.failure = null;
      await tap(tester, find.text(sharedAr.retry));
      expect(find.text(_karim), findsOneWidget);
    });

    testWidgets('are hidden once the request is booked', (tester) async {
      await openRequest(tester);
      app.requests.requests[0] = RequestDetails(
        request: ServiceRequest(
          id: 'r1',
          customerId: 'user-1',
          categoryId: 'category-1',
          description: 'حنفية المطبخ',
          areaId: 'area-1',
          windowStart: _request.request.windowStart,
          windowEnd: _request.request.windowEnd,
          status: RequestStatus.booked,
          createdAt: _request.request.createdAt,
        ),
        customerName: 'منى',
        address: home.address,
      );
      app.requests.notifyChange();
      await tester.pumpAndSettle();
      expect(find.text(ar.offersTitle), findsNothing);
    });
  });

  group('accepting an offer', () {
    testWidgets('leads to a booking of its terms', (tester) async {
      await openRequest(tester);
      await tap(tester, inOffer(_karim, ar.offerAccept));
      expect(app.negotiations.negotiations[0].status, NegotiationStatus.agreed);
      expect(find.text(ar.bookingConfirmTitle), findsOneWidget);
      expect(find.text(ar.bookingDepositNote), findsOneWidget);
      expect(find.text(ar.bookingTermsChanged), findsNothing);

      // The payment method and the agreement to the fee are both needed.
      expect(isEnabled(tester, ar.bookingConfirm), isFalse);
      await tap(tester, find.text(ar.paymentInstapay));
      expect(isEnabled(tester, ar.bookingConfirm), isFalse);
      await tap(tester, find.text(feeAgreement));
      await tap(tester, find.text(ar.bookingConfirm));
      expect(app.bookings.confirmation, (1, PaymentMethod.instapay));
      expect(find.text(ar.bookingConfirmed), findsOneWidget);
      expectRequestScreen();
    });

    testWidgets('is sent once', (tester) async {
      await openRequest(tester);
      app.negotiations.pending = Completer();
      await tester.tap(inOffer(_karim, ar.offerAccept));
      await tester.pump();
      for (final button in tester.widgetList<AppButton>(
        find.byWidgetPredicate(
          (widget) =>
              widget is AppButton &&
              [ar.offerAccept, ar.offerNegotiate].contains(widget.label),
        ),
      )) {
        expect(button.onPressed == null || button.isLoading, isTrue);
      }
      app.negotiations.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.text(ar.bookingConfirmTitle), findsOneWidget);
    });

    testWidgets('from a busy provider leaves every offer available', (
      tester,
    ) async {
      app.negotiations = _BusyProvider(
        negotiations: app.negotiations.negotiations,
      );
      await openRequest(tester);
      await tap(tester, inOffer(_karim, ar.offerAccept));
      expect(find.text(sharedAr.errorProviderTimeConflict), findsOneWidget);
      expectRequestScreen();
      expect(app.negotiations.negotiations[0].status, NegotiationStatus.ended);
      expect(inOffer(_karim, ar.offerAccept), findsOneWidget);
      expect(inOffer(_samy, ar.offerAccept), findsOneWidget);
    });

    testWidgets('without a deposit or a fee asks for neither', (tester) async {
      final free = ReceivedOffer(
        id: 'o1',
        terms: _terms(500),
        cancellationFeePiasters: 0,
        createdAt: karim.createdAt,
        providerId: karim.providerId,
        providerName: _karim,
      );
      app.offers.received['r1'] = [free];
      app.negotiations.negotiations[0] = _negotiation(free);
      await openRequest(tester);
      await tap(tester, inOffer(_karim, ar.offerAccept));
      expect(find.text(ar.bookingDepositNote), findsNothing);
      expect(find.byType(CheckboxListTile), findsNothing);
      await tap(tester, find.text(ar.paymentCash));
      expect(isEnabled(tester, ar.bookingConfirm), isTrue);
    });
  });

  group('confirming', () {
    Future<void> openConfirmation(WidgetTester tester) async {
      setNegotiation(NegotiationStatus.agreed);
      await openRequest(tester);
      expect(find.text(ar.negotiationAgreedWith(_karim)), findsOneWidget);
      await tap(tester, find.text(ar.bookingContinue));
    }

    testWidgets('changed terms are shown, and need a new agreement', (
      tester,
    ) async {
      await openConfirmation(tester);
      await fillConfirmation(tester);

      // The provider proposes while the customer presses the button.
      app.negotiations.negotiations[0] = _negotiation(
        karim,
        status: NegotiationStatus.active,
        later: [_proposal(2, _terms(600))],
      );
      app.bookings.failure = const DataFailure('TERMS_CHANGED');
      await tap(tester, find.text(ar.bookingConfirm));
      expect(find.text(sharedAr.errorTermsChanged), findsOneWidget);
      expect(find.text(ar.bookingTermsChanged), findsOneWidget);
      expect(find.text(formatPiasters(60000, _locale)), findsOneWidget);
      expect(find.text(formatPiasters(50000, _locale)), findsNothing);
      expect(isEnabled(tester, ar.bookingConfirm), isFalse);

      app.bookings.failure = null;
      await tap(tester, find.text(feeAgreement));
      await tap(tester, find.text(ar.bookingConfirm));
      expect(app.bookings.confirmation, (2, PaymentMethod.cash));
      expect(app.negotiations.negotiations[0].status, NegotiationStatus.agreed);
    });

    testWidgets('a busy provider sends the customer back to the offers', (
      tester,
    ) async {
      await openConfirmation(tester);
      await fillConfirmation(tester);
      app.bookings.failure = const DataFailure('PROVIDER_TIME_CONFLICT');
      await tap(tester, find.text(ar.bookingConfirm));
      expect(find.text(sharedAr.errorProviderTimeConflict), findsOneWidget);
      expectRequestScreen();
      expect(find.text(ar.offersTitle), findsOneWidget);
    });

    testWidgets('another failure can be tried again', (tester) async {
      await openConfirmation(tester);
      await fillConfirmation(tester);
      app.bookings.failure = const DataFailure.noConnection();
      await tap(tester, find.text(ar.bookingConfirm));
      expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
      app.bookings.failure = null;
      await tap(tester, find.text(ar.bookingConfirm));
      expect(app.bookings.confirmation, (1, PaymentMethod.cash));
    });

    testWidgets('an answer that was lost still ends at the request', (
      tester,
    ) async {
      await openConfirmation(tester);
      setNegotiation(NegotiationStatus.confirmed);
      await tester.pumpAndSettle();
      expect(find.text(ar.bookingConfirmed), findsOneWidget);
      await tap(tester, find.text(ar.backToRequest));
      expectRequestScreen();
    });

    testWidgets('waits when the last proposal is the customer\'s own', (
      tester,
    ) async {
      await openConfirmation(tester);
      await fillConfirmation(tester);
      setNegotiation(
        NegotiationStatus.active,
        later: [_proposal(2, _terms(450), isMine: true)],
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text(feeAgreement));
      expect(find.text(ar.negotiationWaiting(_karim)), findsOneWidget);
      expect(isEnabled(tester, ar.bookingConfirm), isFalse);
    });
  });

  group('negotiating', () {
    Future<void> openNegotiation(WidgetTester tester) async {
      await openRequest(tester);
      await tap(tester, inOffer(_karim, ar.offerNegotiate));
      expect(find.text(ar.negotiationTitle), findsOneWidget);
    }

    testWidgets('goes from a proposal to an answer and a booking', (
      tester,
    ) async {
      await openNegotiation(tester);
      // Only started, not accepted.
      expect(app.negotiations.negotiations[0].status, NegotiationStatus.active);
      expect(find.text(ar.proposalAccept), findsOneWidget);

      await tap(tester, find.text(ar.proposeOther));
      expect(
        tester.widget<TextField>(field(ar.proposePrice)).controller!.text,
        '500',
      );
      await tester.enterText(field(ar.proposePrice), '٤٥٠');
      await tester.enterText(field(ar.proposeDeposit), '');
      await tap(tester, find.byType(DropdownButtonFormField<DateTime>));
      final time = DateTime.utc(2026, 3, 1, 14, 30);
      await tap(tester, find.text(formatCairoTime(time, _locale)).last);
      await tap(tester, find.text(ar.proposeSend));

      final sent = app.negotiations.negotiations[0].latest;
      expect(sent.version, 2);
      expect(sent.terms.pricePiasters, 45000);
      expect(sent.terms.depositPiasters, 0);
      expect(sent.terms.arrivalAt, time);
      expect(find.text(ar.negotiationWaiting(_karim)), findsOneWidget);
      expect(find.text(ar.proposalAccept), findsNothing);
      expect(find.byType(ProposalCard), findsNWidgets(2));

      // The provider answers with other terms.
      setNegotiation(
        NegotiationStatus.active,
        later: [sent, _proposal(3, _terms(480))],
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProposalCard), findsNWidgets(3));
      await tap(tester, find.text(ar.proposalAccept));
      expect(find.text(ar.bookingConfirmTitle), findsOneWidget);
      await fillConfirmation(tester);
      await tap(tester, find.text(ar.bookingConfirm));
      expect(app.bookings.confirmation, (3, PaymentMethod.cash));
      expectRequestScreen();
    });

    testWidgets('continues when the provider accepts', (tester) async {
      setNegotiation(
        NegotiationStatus.active,
        later: [_proposal(2, _terms(450), isMine: true)],
      );
      await openRequest(tester);
      await tap(tester, find.text(ar.negotiationOpen));
      expect(find.text(ar.bookingContinue), findsNothing);
      setNegotiation(
        NegotiationStatus.agreed,
        later: [_proposal(2, _terms(450), isMine: true)],
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text(ar.bookingContinue));
      expect(find.text(ar.bookingConfirmTitle), findsOneWidget);
      expect(find.text(formatPiasters(45000, _locale)), findsOneWidget);
    });

    testWidgets('invalid terms are explained and not sent', (tester) async {
      await openNegotiation(tester);
      await tap(tester, find.text(ar.proposeOther));
      Future<void> expectError(
        String price,
        String deposit,
        String error,
      ) async {
        await tester.enterText(field(ar.proposePrice), price);
        await tester.enterText(field(ar.proposeDeposit), deposit);
        await tap(tester, find.text(ar.proposeSend));
        expect(find.text(error), findsOneWidget);
      }

      await expectError('', '', ar.proposePriceInvalid);
      await expectError('0', '', ar.proposePriceInvalid);
      await expectError('1000001', '', ar.proposePriceInvalid);
      await expectError(
        '49',
        '',
        ar.proposePriceBelowFee(formatPiasters(5000, _locale)),
      );
      await expectError('100', 'x', ar.proposeDepositInvalid);
      await expectError('100', '101', ar.proposeDepositAbovePrice);
      expect(app.negotiations.negotiations[0].latest.version, 1);
    });

    testWidgets('offers only times that are left in the window', (
      tester,
    ) async {
      // The proposed 13:00 has passed.
      app.now = DateTime.utc(2026, 3, 1, 14);
      await openNegotiation(tester);
      await tap(tester, find.text(ar.proposeOther));
      await tap(tester, find.text(ar.proposeSend));
      expect(find.text(ar.proposeArrivalRequired), findsOneWidget);
      final options = tester
          .widget<DropdownButton<DateTime>>(
            find.byType(DropdownButton<DateTime>),
          )
          .items!;
      expect(
        [for (final option in options) option.value],
        [DateTime.utc(2026, 3, 1, 14, 30)],
      );
    });

    testWidgets('says when the window is over', (tester) async {
      app.now = DateTime.utc(2026, 3, 1, 15);
      await openNegotiation(tester);
      await tap(tester, find.text(ar.proposeOther));
      expect(find.text(ar.proposeNoTimes), findsOneWidget);
      expect(isEnabled(tester, ar.proposeSend), isFalse);
    });

    testWidgets('hides the buttons of the offers until it ends', (
      tester,
    ) async {
      await openNegotiation(tester);
      await tap(tester, find.byType(BackButton));
      expect(find.text(ar.negotiationOpenWith(_karim)), findsOneWidget);
      expect(find.text(ar.offerAccept), findsNothing);
      expect(find.text(ar.offerNegotiate), findsNothing);

      await tap(tester, find.text(ar.negotiationOpen));
      await tap(tester, find.text(ar.negotiationEnd));
      await tap(tester, find.text(ar.keep));
      expect(app.negotiations.negotiations[0].isOpen, isTrue);
      await tap(tester, find.text(ar.negotiationEnd));
      await tap(tester, find.text(ar.negotiationEndConfirm));
      expect(find.text(ar.negotiationEnded), findsOneWidget);
      await tap(tester, find.text(ar.backToRequest));
      expectRequestScreen();
      expect(find.text(ar.offerAccept), findsNWidgets(2));
    });

    testWidgets('a proposal that changed meanwhile is shown', (tester) async {
      await openNegotiation(tester);
      app.negotiations.negotiations[0] = _negotiation(
        karim,
        status: NegotiationStatus.active,
        later: [_proposal(2, _terms(600))],
      );
      await tap(tester, find.text(ar.proposalAccept));
      expect(find.text(sharedAr.errorTermsChanged), findsOneWidget);
      expect(find.text(formatPiasters(60000, _locale)), findsOneWidget);
      expect(find.text(ar.negotiationTitle), findsOneWidget);
    });
  });

  group('the chat', () {
    Future<void> openChat(WidgetTester tester) async {
      setNegotiation(NegotiationStatus.active);
      await openRequest(tester);
      await tap(tester, find.text(ar.negotiationOpen));
      await tap(tester, find.text(ar.negotiationChat));
    }

    testWidgets('sends and receives, and keeps a text between the tabs', (
      tester,
    ) async {
      await openChat(tester);
      app.chat.receive('أهلًا');
      await tester.pumpAndSettle();
      expect(find.text('أهلًا'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'السعر');
      await tap(tester, find.text(ar.negotiationTerms));
      await tap(tester, find.text(ar.negotiationChat));
      await tap(tester, find.byTooltip(sharedAr.chatSend));
      expect(app.chat.messages.first.body, 'السعر');
    });

    testWidgets('sends one photo from the gallery', (tester) async {
      app.photos.gallery = [
        Uint8List.fromList([1, 2]),
      ];
      await openChat(tester);
      await tap(tester, find.byTooltip(sharedAr.chatAddImage));
      await tester.tap(find.text(ar.photoFromGallery));
      // The photo itself never loads in a test.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(app.photos.lastLimit, 1);
      expect(app.chat.sentImage, [1, 2]);
    });

    testWidgets('explains a photo that cannot be opened', (tester) async {
      app.photos.fails = true;
      await openChat(tester);
      await tap(tester, find.byTooltip(sharedAr.chatAddImage));
      await tap(tester, find.text(ar.photoFromCamera));
      expect(find.text(ar.photoFailed), findsOneWidget);
      expect(app.chat.messages, isEmpty);
    });
  });

  testWidgets('a notification opens the negotiation above its request', (
    tester,
  ) async {
    setNegotiation(NegotiationStatus.active);
    app.notifications.receive(
      AppNotification(
        id: 'x1',
        audience: NotificationAudience.customer,
        type: NotificationType.proposalReceived,
        data: const {'request_id': 'r1', 'negotiation_id': 'n-o1'},
        createdAt: app.now,
      ),
    );
    await app.pump(tester);
    await tester.pumpAndSettle();
    await openTab(tester, ar.tabNotifications);
    await tap(tester, find.text(sharedAr.notificationProposalReceived));
    expect(find.text(ar.negotiationTitle), findsOneWidget);
    expect(find.text(_karim), findsOneWidget);
    await tap(tester, find.byType(BackButton));
    expectRequestScreen();
    await tap(tester, find.byType(BackButton));
    expect(find.text(sharedAr.notificationProposalReceived), findsOneWidget);
  });

  testWidgets('a notification of a message opens the chat', (tester) async {
    setNegotiation(NegotiationStatus.active);
    app.chat.receive('وصلت');
    app.notifications.receive(
      AppNotification(
        id: 'x1',
        audience: NotificationAudience.customer,
        type: NotificationType.messageReceived,
        data: const {'request_id': 'r1', 'negotiation_id': 'n-o1'},
        createdAt: app.now,
      ),
    );
    await app.pump(tester);
    await tester.pumpAndSettle();
    await openTab(tester, ar.tabNotifications);
    await tap(tester, find.text(sharedAr.notificationMessageReceived));
    expect(find.text('وصلت'), findsOneWidget);
    await tap(tester, find.byType(BackButton));
    expectRequestScreen();
  });

  for (final locale in SharedLocalizations.supportedLocales) {
    testWidgets('every step fits a small phone in $locale', (tester) async {
      useSmallPhone(tester);
      final l10n = lookupCustomerLocalizations(locale);
      Future<void> scrollAndTap(String label) async {
        await tester.scrollUntilVisible(
          find.text(label),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tapInForm(tester, find.text(label));
      }

      app.offers.received['r1'] = [karim];
      await app.pump(tester, locale: locale);
      await tester.pumpAndSettle();
      await openTab(tester, l10n.tabRequests);
      await tester.tap(find.text('حنفية المطبخ'));
      await tester.pumpAndSettle();
      await scrollAndTap(l10n.offerNegotiate);
      await scrollAndTap(l10n.proposeOther);
      await tester.enterText(field(l10n.proposePrice), '1');
      await tapInForm(tester, find.text(l10n.proposeSend));
      await tester.enterText(field(l10n.proposePrice), '450');
      await tapInForm(tester, find.text(l10n.proposeSend));
      expect(find.text(l10n.negotiationTitle), findsOneWidget);
      setNegotiation(NegotiationStatus.agreed);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, 1000));
      await tester.pumpAndSettle();
      await scrollAndTap(l10n.bookingContinue);
      await tapInForm(tester, find.text(l10n.paymentCash));
      await tapInForm(
        tester,
        find.text(l10n.bookingFeeAgreement(formatPiasters(5000, locale))),
      );
      await tapInForm(tester, find.text(l10n.bookingConfirm));
      expect(app.bookings.confirmation, (1, PaymentMethod.cash));
    });
  }
}
