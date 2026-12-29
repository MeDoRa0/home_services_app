import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/notifications/notification_text.dart';
import 'package:shared/testing.dart';

const _customer = NotificationAudience.customer;

final _ar = lookupSharedLocalizations(const Locale('ar'));

AppNotification _notification(
  int number, {
  NotificationAudience audience = _customer,
  NotificationType type = NotificationType.offerReceived,
  bool isRead = false,
}) => AppNotification(
  id: 'n$number',
  audience: audience,
  type: type,
  data: {'request_id': 'r$number'},
  isRead: isRead,
  createdAt: DateTime.utc(2026, 3, 1, 10),
);

void main() {
  late FakeNotificationRepository repository;
  late List<AppNotification> opened;

  setUp(() {
    repository = FakeNotificationRepository();
    opened = [];
  });

  /// Shows the center under a badge, like the apps do.
  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
  }) => tester.pumpWidget(
    ProviderScope(
      overrides: [notificationRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        theme: buildAppTheme(AppBrand.customer),
        locale: locale,
        supportedLocales: SharedLocalizations.supportedLocales,
        localizationsDelegates: SharedLocalizations.localizationsDelegates,
        home: Scaffold(
          appBar: AppBar(
            title: Consumer(
              builder: (_, ref, _) => Text(
                'badge '
                '${ref.watch(unreadNotificationCountProvider(_customer)).value}',
              ),
            ),
          ),
          body: NotificationCenter(audience: _customer, onOpen: opened.add),
        ),
      ),
    ),
  );

  final offer = find.text(_ar.notificationOfferReceived);
  final unreadDot = find.byIcon(Icons.circle);

  testWidgets('loads, fails, and loads again', (tester) async {
    repository
      ..notifications = [_notification(1)]
      ..pending = Completer();
    await pump(tester);
    expect(find.byType(LoadingView), findsOneWidget);

    repository.failure = const DataFailure.noConnection();
    repository.pending!.complete();
    await tester.pumpAndSettle();
    expect(find.text(_ar.errorNoConnection), findsOneWidget);

    repository.failure = null;
    await tester.tap(find.text(_ar.retry));
    await tester.pumpAndSettle();
    expect(offer, findsOneWidget);
  });

  testWidgets('shows only the notifications of its app', (tester) async {
    repository.notifications = [
      _notification(1, audience: NotificationAudience.provider),
    ];
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text(_ar.notificationsEmpty), findsOneWidget);
    expect(find.text(_ar.notificationsMarkAllRead), findsNothing);
    expect(find.text('badge 0'), findsOneWidget);
  });

  testWidgets('a new notification appears without a refresh', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('badge 0'), findsOneWidget);

    repository.receive(_notification(1));
    await tester.pumpAndSettle();
    expect(offer, findsOneWidget);
    expect(find.text('badge 1'), findsOneWidget);
  });

  testWidgets('one that arrives during the first load is not lost', (
    tester,
  ) async {
    final firstLoad = repository.pending = Completer();
    await pump(tester);
    repository.receive(_notification(1));
    await tester.pump();
    firstLoad.complete();
    await tester.pumpAndSettle();
    expect(offer, findsOneWidget);
  });

  testWidgets('the list is read again when the app returns', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();

    // Added without a change event, as when the connection was lost.
    repository.notifications = [_notification(1)];
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(offer, findsOneWidget);
    expect(find.text('badge 1'), findsOneWidget);
  });

  testWidgets('a tap opens the notification and marks it as read', (
    tester,
  ) async {
    repository.notifications = [_notification(1)];
    await pump(tester);
    await tester.pumpAndSettle();
    expect(unreadDot, findsOneWidget);

    await tester.tap(offer);
    await tester.pumpAndSettle();
    expect(opened.single.data, {'request_id': 'r1'});
    expect(unreadDot, findsNothing);
    expect(find.text('badge 0'), findsOneWidget);
  });

  testWidgets('it still opens when marking fails', (tester) async {
    repository.notifications = [_notification(1)];
    await pump(tester);
    await tester.pumpAndSettle();

    repository.failure = const DataFailure.noConnection();
    await tester.tap(offer);
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
    expect(offer, findsOneWidget);
  });

  testWidgets('marks all as read, or says why not', (tester) async {
    repository.notifications = [_notification(1), _notification(2)];
    await pump(tester);
    await tester.pumpAndSettle();
    final markAll = find.text(_ar.notificationsMarkAllRead);

    repository.failure = const DataFailure.noConnection();
    await tester.tap(markAll);
    await tester.pumpAndSettle();
    expect(find.text(_ar.errorNoConnection), findsOneWidget);
    expect(offer, findsNWidgets(2));

    repository.failure = null;
    await tester.tap(markAll);
    await tester.pumpAndSettle();
    expect(markAll, findsNothing);
    expect(find.text('badge 0'), findsOneWidget);
  });

  testWidgets('shows more, and keeps them after a change', (tester) async {
    repository.notifications = [
      for (var i = 1; i <= 24; i++) _notification(i, isRead: true),
      _notification(25, type: NotificationType.reviewReceived, isRead: true),
    ];
    await pump(tester);
    await tester.pumpAndSettle();
    final more = find.text(_ar.notificationsMore);
    final oldest = find.text(_ar.notificationReviewReceived);

    await tester.scrollUntilVisible(more, 300);
    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(oldest, 300);
    expect(more, findsNothing);

    // 26 now, of which the 25 newest are read again. The oldest needs a tap.
    repository.receive(_notification(26));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(more, 300);
    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(oldest, 300);
    expect(more, findsNothing);
  });

  testWidgets('pulling down refreshes', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    repository.notifications = [_notification(1)];

    await tester.fling(
      find.text(_ar.notificationsEmpty),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(offer, findsOneWidget);
  });

  for (final locale in SharedLocalizations.supportedLocales) {
    testWidgets('every type has its own text and fits a phone in $locale', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(360, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      repository.notifications = [
        for (final (index, type) in NotificationType.values.indexed)
          _notification(index, type: type),
      ];

      final l10n = lookupSharedLocalizations(locale);
      final texts = {
        for (final type in NotificationType.values)
          notificationText(l10n, type),
      };
      expect(texts, hasLength(NotificationType.values.length));

      await pump(tester, locale: locale);
      await tester.pumpAndSettle();
      expect(find.text(texts.first), findsOneWidget);
      // Every card is laid out on the way to the button at the end.
      await tester.scrollUntilVisible(find.text(l10n.notificationsMore), 300);
    });
  }
}
