import 'dart:async';

import '../data/fake_requests.dart';
import 'app_notification.dart';
import 'notification_repository.dart';

/// An in-memory [NotificationRepository] for tests.
class FakeNotificationRepository
    with FakeRequests
    implements NotificationRepository {
  FakeNotificationRepository({this.notifications = const []});

  /// Newest first.
  List<AppNotification> notifications;

  final _changes = StreamController<void>.broadcast();

  /// Adds a notification as if the server had sent it.
  void receive(AppNotification item) {
    notifications = [item, ...notifications];
    _changes.add(null);
  }

  @override
  Stream<void> changes(NotificationAudience audience) => _changes.stream;

  Iterable<AppNotification> _of(NotificationAudience audience) =>
      notifications.where((item) => item.audience == audience);

  @override
  Future<List<AppNotification>> getPage(
    NotificationAudience audience, {
    AppNotification? last,
    int limit = 20,
  }) async {
    await request();
    final items = _of(audience).toList();
    final start = last == null
        ? 0
        : items.indexWhere((item) => item.id == last.id) + 1;
    return items.skip(start).take(limit).toList();
  }

  @override
  Future<int> getUnreadCount(NotificationAudience audience) async {
    await request();
    return _of(audience).where((item) => !item.isRead).length;
  }

  @override
  Future<void> markRead(NotificationAudience audience, List<String> ids) =>
      _markRead(audience, (item) => ids.contains(item.id));

  @override
  Future<void> markAllRead(NotificationAudience audience) =>
      _markRead(audience, (_) => true);

  Future<void> _markRead(
    NotificationAudience audience,
    bool Function(AppNotification item) isChosen,
  ) async {
    await request();
    notifications = [
      for (final item in notifications)
        item.audience == audience && isChosen(item)
            ? AppNotification(
                id: item.id,
                audience: item.audience,
                type: item.type,
                data: item.data,
                isRead: true,
                createdAt: item.createdAt,
              )
            : item,
    ];
  }
}
