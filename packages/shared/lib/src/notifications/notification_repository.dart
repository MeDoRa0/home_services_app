import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_request.dart';
import '../data/table_changes.dart';
import 'app_notification.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => SupabaseNotificationRepository(Supabase.instance.client),
);

/// The signed-in user's notifications in one app. Methods throw only
/// `DataFailure`.
abstract interface class NotificationRepository {
  /// The newest notifications, or the next ones after [last], which is the
  /// last notification of the previous page. A page shorter than [limit] is
  /// the final one.
  Future<List<AppNotification>> getPage(
    NotificationAudience audience, {
    AppNotification? last,
    int limit = 20,
  });

  Future<int> getUnreadCount(NotificationAudience audience);

  /// Emits when the other methods may have new answers.
  Stream<void> changes(NotificationAudience audience);

  Future<void> markRead(NotificationAudience audience, List<String> ids);

  Future<void> markAllRead(NotificationAudience audience);
}

class SupabaseNotificationRepository implements NotificationRepository {
  const SupabaseNotificationRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<AppNotification>> getPage(
    NotificationAudience audience, {
    AppNotification? last,
    int limit = 20,
  }) => guardRequest(() async {
    var query = _client
        .from('notifications')
        .select('id, audience, type, data, read_at, created_at')
        .eq('user_id', requireUserId(_client))
        .eq('audience', audience.name);
    if (last != null) {
      // Notifications of one transaction share a time, so the id decides
      // between them.
      final time = last.createdAt.toIso8601String();
      query = query.or(
        'created_at.lt."$time",and(created_at.eq."$time",id.lt.${last.id})',
      );
    }
    final rows = await query.order('created_at').order('id').limit(limit);
    return rows.map(AppNotification.fromJson).toList();
  });

  @override
  Future<int> getUnreadCount(NotificationAudience audience) => guardRequest(
    () => _client
        .from('notifications')
        .count()
        .eq('user_id', requireUserId(_client))
        .eq('audience', audience.name)
        .isFilter('read_at', null),
  );

  /// Also emits for the other audience, as Realtime was given one filter.
  @override
  Stream<void> changes(NotificationAudience audience) => tableChanges(
    _client,
    table: 'notifications',
    column: 'user_id',
    value: requireUserId(_client),
  );

  @override
  Future<void> markRead(NotificationAudience audience, List<String> ids) =>
      _markRead(audience, ids);

  @override
  Future<void> markAllRead(NotificationAudience audience) =>
      _markRead(audience, null);

  /// Null [ids] means every notification of [audience].
  Future<void> _markRead(NotificationAudience audience, List<String>? ids) =>
      guardRequest(
        () => _client.rpc<void>(
          'mark_notifications_read',
          params: {'p_audience': audience.name, 'p_ids': ids},
        ),
      );
}
