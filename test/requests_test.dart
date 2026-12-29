import 'dart:async';

import 'package:customer_app/src/l10n/customer_localizations.dart';
import 'package:customer_app/src/widgets/photo_grid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import 'helpers/test_app.dart';

RequestDetails _details(
  String id, {
  RequestStatus status = RequestStatus.open,
  String categoryId = 'category-1',
  List<String> mediaPaths = const [],
}) => RequestDetails(
  request: ServiceRequest(
    id: id,
    customerId: 'user-1',
    categoryId: categoryId,
    description: 'وصف $id',
    areaId: 'area-1',
    windowStart: DateTime.utc(2026, 3, 1, 12),
    windowEnd: DateTime.utc(2026, 3, 1, 15),
    status: status,
    createdAt: DateTime.utc(2026, 3, 1, 8),
  ),
  customerName: 'منى',
  address: home.address,
  mediaPaths: mediaPaths,
);

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  Future<void> openRequests(WidgetTester tester) async {
    await app.pump(tester);
    await tester.pumpAndSettle();
    await openTab(tester, ar.tabRequests);
  }

  Future<void> openDetails(WidgetTester tester, String id) async {
    await openRequests(tester);
    await tester.tap(find.text('وصف $id'));
    await tester.pumpAndSettle();
    expect(find.text(ar.requestDetailsTitle), findsOneWidget);
  }

  Future<void> openCancelSheet(WidgetTester tester) async {
    await tapInForm(tester, find.text(ar.requestCancel));
    expect(find.text(ar.requestCancelReason), findsOneWidget);
  }

  FilledButton confirmButton(WidgetTester tester) => tester.widget(
    find.ancestor(
      of: find.text(ar.requestCancelConfirm),
      matching: find.byType(FilledButton),
    ),
  );

  group('the list', () {
    testWidgets('separates current from past, without the expired', (
      tester,
    ) async {
      app.requests.requests.addAll([
        for (final status in RequestStatus.values)
          _details(status.name, status: status),
      ]);
      await openRequests(tester);
      expect(find.text('وصف open'), findsOneWidget);
      expect(find.text(ar.requestStatusOpen), findsOneWidget);
      expect(find.text('وصف booked'), findsOneWidget);
      expect(find.text(ar.requestStatusBooked), findsOneWidget);
      expect(find.text('وصف completed'), findsNothing);

      await tester.tap(find.text(ar.requestsPast));
      await tester.pumpAndSettle();
      expect(find.text('وصف open'), findsNothing);
      expect(find.text('وصف completed'), findsOneWidget);
      expect(find.text('وصف cancelled'), findsOneWidget);
      expect(find.text('وصف expired'), findsNothing);
    });

    testWidgets('a request that expires on the server disappears', (
      tester,
    ) async {
      app.requests.requests.add(_details('a'));
      await openRequests(tester);
      expect(find.text('وصف a'), findsOneWidget);

      app.requests.requests[0] = _details('a', status: RequestStatus.expired);
      app.requests.notifyChange();
      await tester.pumpAndSettle();
      expect(find.text('وصف a'), findsNothing);
      expect(find.text(ar.requestsEmpty), findsOneWidget);
    });

    testWidgets('a new request appears without a refresh', (tester) async {
      app.addresses.addresses.add(home);
      await openRequests(tester);
      await tester.tap(find.text(ar.requestService));
      await tester.pumpAndSettle();
      await tapInForm(tester, find.text(ar.requestCategory));
      await tester.tap(find.text('سباكة').last);
      await tester.pumpAndSettle();
      await tester.enterText(field(ar.requestDescription), 'حنفية');
      await tapInForm(tester, find.text(ar.requestSend));
      expect(find.text('حنفية'), findsOneWidget);
    });

    testWidgets('a failed load can be retried, and a failed refresh keeps the '
        'list', (tester) async {
      app.requests
        ..requests.add(_details('a'))
        ..failure = const DataFailure.noConnection();
      await openRequests(tester);
      expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
      app.requests.failure = null;
      await tester.tap(find.text(sharedAr.retry));
      await tester.pumpAndSettle();
      expect(find.text('وصف a'), findsOneWidget);

      app.requests.failure = const DataFailure.noConnection();
      await tester.fling(find.text('وصف a'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('وصف a'), findsOneWidget);
      expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
    });

    testWidgets('a service that is no longer offered gets a general name', (
      tester,
    ) async {
      app.requests.requests.add(_details('a', categoryId: 'old'));
      await openRequests(tester);
      expect(find.text(ar.requestUnknownCategory), findsOneWidget);
    });
  });

  group('the details', () {
    testWidgets('show the service, address, time, and photos', (tester) async {
      app.requests.requests.add(
        _details('a', mediaPaths: ['user-1/1.jpg', 'user-1/2.jpg']),
      );
      await openDetails(tester, 'a');
      expect(find.text('سباكة'), findsOneWidget);
      expect(find.text('المعادي، شارع 9، عمارة 12، الدور 3'), findsOneWidget);
      const locale = Locale('ar');
      expect(
        find.text(
          ar.requestWindowValue(
            formatCairoDate(DateTime.utc(2026, 3, 1, 12), locale),
            formatCairoTime(DateTime.utc(2026, 3, 1, 12), locale),
            formatCairoTime(DateTime.utc(2026, 3, 1, 15), locale),
          ),
        ),
        findsOneWidget,
      );
      expect(tester.widget<PhotoGrid>(find.byType(PhotoGrid)).urls, [
        'https://example.com/user-1/1.jpg',
        'https://example.com/user-1/2.jpg',
      ]);

      await tapInForm(tester, find.bySemanticsLabel(ar.photoOpen).first);
      await tester.tap(find.byTooltip(ar.photoClose));
      await tester.pumpAndSettle();
      expect(find.text(ar.requestDetailsTitle), findsOneWidget);
    });

    testWidgets('follow a change on the server', (tester) async {
      app.requests.requests.add(_details('a'));
      await openDetails(tester, 'a');
      app.requests.requests[0] = _details('a', status: RequestStatus.booked);
      app.requests.notifyChange();
      await tester.pumpAndSettle();
      expect(find.text(ar.requestStatusBooked), findsOneWidget);
      expect(find.text(ar.requestCancel), findsNothing);
    });

    for (final status in RequestStatus.values) {
      final isOpen = status == RequestStatus.open;
      testWidgets('a request that is ${status.name} '
          '${isOpen ? 'can' : 'cannot'} be cancelled', (tester) async {
        app.requests.requests.add(_details('a', status: status));
        // Also reaches the expired one, which is not in the list.
        app.notifications.receive(
          AppNotification(
            id: 'n1',
            audience: NotificationAudience.customer,
            type: NotificationType.offerReceived,
            data: const {'request_id': 'a'},
            createdAt: app.now,
          ),
        );
        await app.pump(tester);
        await tester.pumpAndSettle();
        await openTab(tester, ar.tabNotifications);
        await tester.tap(find.text(sharedAr.notificationOfferReceived));
        await tester.pumpAndSettle();
        expect(find.text('وصف a'), findsOneWidget);
        expect(
          find.text(ar.requestCancel),
          isOpen ? findsOneWidget : findsNothing,
        );
      });
    }
  });

  testWidgets('the notification of an expired request opens a new one', (
    tester,
  ) async {
    app.notifications.receive(
      AppNotification(
        id: 'n1',
        audience: NotificationAudience.customer,
        type: NotificationType.requestExpiredNoOffers,
        data: const {'request_id': 'a'},
        createdAt: app.now,
      ),
    );
    await app.pump(tester);
    await tester.pumpAndSettle();
    await openTab(tester, ar.tabNotifications);
    await tester.tap(find.text(sharedAr.notificationRequestExpiredNoOffers));
    await tester.pumpAndSettle();
    expect(find.text(ar.newRequestTitle), findsOneWidget);
  });

  group('cancelling', () {
    testWidgets('needs a reason, and moves the request to the past', (
      tester,
    ) async {
      app.requests.requests.add(_details('a'));
      await openDetails(tester, 'a');
      await openCancelSheet(tester);
      expect(confirmButton(tester).onPressed, isNull);
      expect(field(ar.requestCancelNote), findsNothing);

      await tester.tap(find.text(ar.cancelReasonFoundFaster));
      await tester.pumpAndSettle();
      await tester.tap(find.text(ar.requestCancelConfirm));
      await tester.pumpAndSettle();
      expect(app.requests.cancellation, (
        CustomerCancelReason.foundFaster,
        null,
      ));
      expect(find.text(ar.requestCancelled), findsOneWidget);
      expect(find.text(ar.requestStatusCancelled), findsOneWidget);
      expect(find.text(ar.requestCancel), findsNothing);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(ar.requestsEmpty), findsOneWidget);
    });

    testWidgets('only another reason has a note', (tester) async {
      app.requests.requests.add(_details('a'));
      await openDetails(tester, 'a');
      await openCancelSheet(tester);
      await tester.tap(find.text(ar.cancelReasonOther));
      await tester.pumpAndSettle();
      await tester.enterText(field(ar.requestCancelNote), 'سافرت');
      await tapInForm(tester, find.text(ar.requestCancelConfirm));
      expect(app.requests.cancellation, (CustomerCancelReason.other, 'سافرت'));
    });

    testWidgets('a note typed before another reason was chosen is not sent', (
      tester,
    ) async {
      app.requests.requests.add(_details('a'));
      await openDetails(tester, 'a');
      await openCancelSheet(tester);
      await tester.tap(find.text(ar.cancelReasonOther));
      await tester.pumpAndSettle();
      await tester.enterText(field(ar.requestCancelNote), 'سافرت');
      await tapInForm(tester, find.text(ar.cancelReasonProblemSolved));
      await tapInForm(tester, find.text(ar.requestCancelConfirm));
      expect(app.requests.cancellation, (
        CustomerCancelReason.problemSolved,
        null,
      ));
    });

    testWidgets('is sent once, and a failure keeps the reason', (tester) async {
      app.requests.requests.add(_details('a'));
      await openDetails(tester, 'a');
      await openCancelSheet(tester);
      await tester.tap(find.text(ar.cancelReasonProblemSolved));
      await tester.pumpAndSettle();

      app.requests.pending = Completer();
      await tester.tap(find.text(ar.requestCancelConfirm));
      await tester.pump();
      expect(confirmButton(tester).onPressed, isNull);

      app.requests.failure = const DataFailure.noConnection();
      app.requests.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
      expect(app.requests.cancellation, isNull);

      app.requests.failure = null;
      await tester.tap(find.text(ar.requestCancelConfirm));
      await tester.pumpAndSettle();
      expect(app.requests.cancellation?.$1, CustomerCancelReason.problemSolved);
    });

    testWidgets('a request that was booked meanwhile is explained', (
      tester,
    ) async {
      app.requests.requests.add(_details('a'));
      await openDetails(tester, 'a');
      await openCancelSheet(tester);
      await tester.tap(find.text(ar.cancelReasonProblemSolved));
      await tester.pumpAndSettle();
      app.requests.requests[0] = _details('a', status: RequestStatus.booked);
      await tester.tap(find.text(ar.requestCancelConfirm));
      await tester.pumpAndSettle();
      expect(find.text(sharedAr.errorRequestNotOpen), findsOneWidget);
      expect(find.text(ar.requestStatusBooked), findsOneWidget);
    });
  });

  for (final locale in SharedLocalizations.supportedLocales) {
    testWidgets('everything fits a small phone in $locale', (tester) async {
      useSmallPhone(tester);
      final l10n = lookupCustomerLocalizations(locale);
      app.requests.requests.add(_details('a', mediaPaths: ['user-1/1.jpg']));
      await app.pump(tester, locale: locale);
      await tester.pumpAndSettle();
      await openTab(tester, l10n.tabRequests);
      await tester.tap(find.text('وصف a'));
      await tester.pumpAndSettle();
      // The last items are only built once they are near the screen.
      await tester.scrollUntilVisible(
        find.text(l10n.requestCancel),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tapInForm(tester, find.text(l10n.requestCancel));
      await tapInForm(tester, find.text(l10n.cancelReasonOther));
      await tapInForm(tester, find.text(l10n.requestCancelConfirm));
      expect(app.requests.cancellation?.$1, CustomerCancelReason.other);
    });
  }
}
