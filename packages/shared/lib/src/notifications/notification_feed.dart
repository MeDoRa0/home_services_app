import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/data_failure.dart';
import 'app_notification.dart';
import 'notification_repository.dart';

const _pageSize = 20;

/// Counts the moments when notifications should be read again: a change on the
/// server, a new connection, and the return of the app to the foreground.
final _changesProvider = NotifierProvider.autoDispose
    .family<_Changes, int, NotificationAudience>(_Changes.new);

class _Changes extends Notifier<int> {
  _Changes(this._audience);

  final NotificationAudience _audience;

  @override
  int build() {
    final subscription = ref
        .watch(notificationRepositoryProvider)
        .changes(_audience)
        .listen((_) => state++);
    final lifecycle = AppLifecycleListener(onResume: () => state++);
    ref
      ..onDispose(subscription.cancel)
      ..onDispose(lifecycle.dispose);
    return 0;
  }
}

/// For a badge. It has no value before the first answer.
final unreadNotificationCountProvider = FutureProvider.autoDispose
    .family<int, NotificationAudience>((ref, audience) {
      ref.watch(_changesProvider(audience));
      return ref.watch(notificationRepositoryProvider).getUnreadCount(audience);
    }, retry: (_, _) => null);

/// The loaded notifications, newest first.
class NotificationFeed {
  const NotificationFeed({required this.items, required this.hasMore});

  final List<AppNotification> items;
  final bool hasMore;

  bool get hasUnread => items.any((item) => !item.isRead);
}

final notificationFeedProvider = AsyncNotifierProvider.autoDispose
    .family<NotificationFeedController, NotificationFeed, NotificationAudience>(
      NotificationFeedController.new,
      retry: (_, _) => null,
    );

class NotificationFeedController extends AsyncNotifier<NotificationFeed> {
  NotificationFeedController(this._audience);

  final NotificationAudience _audience;

  /// The latest read of the whole list. Answers to older reads are dropped.
  int _latestRead = 0;

  NotificationRepository get _repository =>
      ref.read(notificationRepositoryProvider);

  @override
  Future<NotificationFeed> build() {
    ref
      ..watch(notificationRepositoryProvider)
      ..listen(_changesProvider(_audience), (_, _) => _refreshQuietly());
    return _read(_pageSize);
  }

  Future<NotificationFeed> _read(int limit) async {
    final items = await _repository.getPage(_audience, limit: limit);
    return NotificationFeed(items: items, hasMore: items.length == limit);
  }

  /// Reads everything that is loaded again. Throws [DataFailure].
  Future<void> refresh() async {
    final read = ++_latestRead;
    if (state.isLoading) {
      // The first read would otherwise finish later and replace this one.
      try {
        await future;
      } on DataFailure {
        // This read tries again.
      }
      if (!ref.mounted || read != _latestRead) return;
    }
    final loaded = state.value?.items.length ?? 0;
    final feed = await _read(loaded > _pageSize ? loaded : _pageSize);
    if (ref.mounted && read == _latestRead) state = AsyncData(feed);
  }

  /// The list on the screen stays when this fails. The next change, or the
  /// user, tries again.
  Future<void> _refreshQuietly() async {
    try {
      await refresh();
    } on DataFailure {
      // See above.
    }
  }

  /// Throws [DataFailure].
  Future<void> loadMore() async {
    final feed = state.value;
    if (feed == null || !feed.hasMore) return;
    final read = _latestRead;
    final page = await _repository.getPage(
      _audience,
      last: feed.items.last,
      limit: _pageSize,
    );
    if (!ref.mounted || read != _latestRead) return;
    state = AsyncData(
      NotificationFeed(
        items: [...feed.items, ...page],
        hasMore: page.length == _pageSize,
      ),
    );
  }

  /// Failing leaves the notification unread, which harms nothing.
  Future<void> markRead(AppNotification item) async {
    if (item.isRead) return;
    try {
      await _repository.markRead(_audience, [item.id]);
    } on DataFailure {
      return;
    }
    await _afterMarking();
  }

  /// Throws [DataFailure].
  Future<void> markAllRead() async {
    await _repository.markAllRead(_audience);
    await _afterMarking();
  }

  /// Does not wait for the server to report the change.
  Future<void> _afterMarking() async {
    if (!ref.mounted) return;
    ref.invalidate(unreadNotificationCountProvider(_audience));
    await _refreshQuietly();
  }
}
