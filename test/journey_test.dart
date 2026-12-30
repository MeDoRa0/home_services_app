import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import 'helpers/test_app.dart';

const _locale = Locale('ar');
const _karim = 'كريم محمود';

/// What the server and the provider do during the journey.
class _OtherSide {
  _OtherSide(this.app);

  final TestApp app;

  String get _requestId => app.requests.requests.single.request.id;

  void sendOffer() {
    final request = app.requests.requests.single.request;
    final offer = ReceivedOffer(
      id: 'o1',
      terms: Terms(
        pricePiasters: 50000,
        arrivalAt: request.windowStart,
        depositPiasters: 0,
      ),
      cancellationFeePiasters: 5000,
      createdAt: app.now,
      providerId: 'provider-1',
      providerName: _karim,
      isNew: true,
    );
    app.offers.received[_requestId] = [offer];
    // The fake opens this one when the customer starts to negotiate.
    app.negotiations.negotiations.add(
      _negotiation(NegotiationStatus.ended, [
        Proposal(
          version: 1,
          isMine: false,
          terms: offer.terms,
          createdAt: app.now,
        ),
      ]),
    );
    app.offers.notifyChange();
  }

  void acceptProposal() {
    final proposals = app.negotiations.negotiations.single.proposals;
    app.negotiations.negotiations[0] = _negotiation(
      NegotiationStatus.agreed,
      proposals,
    );
    // The booking that the confirmation returns.
    app.bookings.bookings.add(
      Booking(
        id: 'b1',
        requestId: _requestId,
        negotiationId: 'n1',
        categoryId: plumbing.id,
        areaId: maadi.id,
        providerId: 'provider-1',
        customerName: 'منى',
        providerName: _karim,
        terms: proposals.last.terms,
        cancellationFeePiasters: 5000,
        paymentMethod: PaymentMethod.cash,
      ),
    );
    app.negotiations.notifyChange();
  }

  void setRequestStatus(RequestStatus status) {
    final details = app.requests.requests.single;
    final old = details.request;
    app.requests.requests[0] = RequestDetails(
      request: ServiceRequest(
        id: old.id,
        customerId: old.customerId,
        categoryId: old.categoryId,
        description: old.description,
        areaId: old.areaId,
        windowStart: old.windowStart,
        windowEnd: old.windowEnd,
        status: status,
        createdAt: old.createdAt,
      ),
      customerName: details.customerName,
      address: details.address,
    );
    app.requests.notifyChange();
  }

  Future<void> work(Future<void> Function(String bookingId) step) async {
    await step('b1');
    app.bookings.notifyChange();
  }

  Negotiation _negotiation(
    NegotiationStatus status,
    List<Proposal> proposals,
  ) => Negotiation(
    id: 'n1',
    requestId: _requestId,
    offerId: 'o1',
    providerId: 'provider-1',
    customerName: 'منى',
    providerName: _karim,
    status: status,
    cancellationFeePiasters: 5000,
    proposals: proposals,
  );
}

void main() {
  testWidgets('a customer goes from a request to its review', (tester) async {
    // Tall enough for a list to build all of its items.
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(600, 2400);
    addTearDown(tester.view.reset);
    final app = TestApp()..addresses.addresses.add(home);
    final otherSide = _OtherSide(app);
    final bookings = app.bookings;
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await app.pump(tester);
    await tester.pumpAndSettle();

    // The request
    await tap(find.text(plumbing.nameAr));
    await tester.enterText(field(ar.requestDescription), 'حنفية المطبخ');
    await tapInForm(tester, find.text(ar.requestSend));
    expect(find.text(ar.requestSent), findsOneWidget);
    await openTab(tester, ar.tabRequests);
    await tap(find.text('حنفية المطبخ'));
    expect(find.text(ar.requestOpenHint), findsOneWidget);

    // The offer and the negotiation
    otherSide.sendOffer();
    await tester.pumpAndSettle();
    await tap(find.text(ar.offerNegotiate));
    await tap(find.text(ar.proposeOther));
    await tester.enterText(field(ar.proposePrice), '400');
    await tap(find.text(ar.proposeSend));
    expect(find.text(ar.negotiationWaiting(_karim)), findsOneWidget);
    otherSide.acceptProposal();
    await tester.pumpAndSettle();

    // The booking
    await tap(find.text(ar.bookingContinue));
    await tap(find.text(ar.paymentCash));
    await tap(find.text(ar.bookingFeeAgreement(formatPiasters(5000, _locale))));
    await tap(find.text(ar.bookingConfirm));
    expect(bookings.confirmation, (2, PaymentMethod.cash));
    otherSide.setRequestStatus(RequestStatus.booked);
    await tester.pumpAndSettle();
    await tap(find.widgetWithText(AppButton, ar.bookingFollow));
    expect(find.text(formatPiasters(40000, _locale)), findsOneWidget);

    // The arrival
    await otherSide.work(bookings.startTrip);
    await tester.pumpAndSettle();
    await tap(find.text(ar.arrivalCodeShow));
    expect(find.text('1234 5678'), findsOneWidget);
    await otherSide.work((id) => bookings.confirmArrival(id, '12345678'));
    await tester.pumpAndSettle();
    await tap(find.text(ar.backToBooking));

    // The end
    await otherSide.work(bookings.startWork);
    await otherSide.work(bookings.requestCompletion);
    await tester.pumpAndSettle();
    await tap(find.text(ar.completionYes));
    otherSide.setRequestStatus(RequestStatus.completed);
    await tester.pumpAndSettle();

    // The review
    await tap(find.text(ar.reviewWrite));
    for (final stars in find.byType(StarRating).evaluate().toList()) {
      await tap(
        find
            .descendant(
              of: find.byElementPredicate((element) => element == stars),
              matching: find.byType(InkResponse),
            )
            .last,
      );
    }
    await tap(find.text(ar.reviewSend));
    expect(app.reviews.reviews.single.ratings.overall, 5);
    expect(find.text(ar.reviewOwn), findsOneWidget);

    await tap(find.byType(BackButton));
    expect(find.text(ar.requestStatusCompleted), findsOneWidget);
  });
}
