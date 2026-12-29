import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/data_failure.dart';
import '../l10n/shared_localizations.dart';
import '../theme/app_theme.dart';
import '../utils/cairo_time.dart';
import '../utils/error_message.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import 'app_notification.dart';
import 'notification_feed.dart';
import 'notification_text.dart';

/// The notifications of one app, for the body of a screen.
class NotificationCenter extends ConsumerWidget {
  const NotificationCenter({
    super.key,
    required this.audience,
    required this.onOpen,
  });

  final NotificationAudience audience;

  /// Opens what the tapped notification is about, from its type and data.
  final ValueChanged<AppNotification> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = notificationFeedProvider(audience);
    final feed = ref.watch(provider);
    if (feed.value case final value?) {
      return RefreshIndicator(
        onRefresh: () =>
            _showFailure(context, ref.read(provider.notifier).refresh),
        child: _FeedList(audience: audience, feed: value, onOpen: onOpen),
      );
    }
    if (feed.error case final error? when !feed.isLoading) {
      return ErrorView(
        message: failureMessage(SharedLocalizations.of(context), error),
        onRetry: () => ref.invalidate(provider),
      );
    }
    return const LoadingView();
  }
}

/// Runs [action], and tells the user if it fails.
Future<void> _showFailure(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } on DataFailure catch (failure) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(failureMessage(SharedLocalizations.of(context), failure)),
      ),
    );
  }
}

class _FeedList extends ConsumerWidget {
  const _FeedList({
    required this.audience,
    required this.feed,
    required this.onOpen,
  });

  final NotificationAudience audience;
  final NotificationFeed feed;
  final ValueChanged<AppNotification> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SharedLocalizations.of(context);
    final controller = ref.read(notificationFeedProvider(audience).notifier);
    // Both can be pulled down to refresh, even when they fit the screen.
    const physics = AlwaysScrollableScrollPhysics();
    if (feed.items.isEmpty) {
      return CustomScrollView(
        physics: physics,
        slivers: [
          SliverFillRemaining(
            child: EmptyView(
              icon: Icons.notifications_outlined,
              title: l10n.notificationsEmpty,
            ),
          ),
        ],
      );
    }
    return ListView(
      physics: physics,
      padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
      children: [
        if (feed.hasUnread)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => _showFailure(context, controller.markAllRead),
              child: Text(l10n.notificationsMarkAllRead),
            ),
          ),
        for (final item in feed.items)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.sm),
            child: _NotificationTile(
              item: item,
              onTap: () {
                controller.markRead(item);
                onOpen(item);
              },
            ),
          ),
        if (feed.hasMore) _MoreButton(onPressed: controller.loadMore),
      ],
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = SharedLocalizations.of(context);
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notificationText(l10n, item.type),
                  style: item.isRead
                      ? null
                      : const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  formatCairoDateTime(
                    item.createdAt,
                    Localizations.localeOf(context),
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (!item.isRead) ...[
            const SizedBox(width: AppSpacing.md),
            Icon(
              Icons.circle,
              size: 10,
              color: theme.colorScheme.primary,
              semanticLabel: l10n.notificationUnread,
            ),
          ],
        ],
      ),
    );
  }
}

class _MoreButton extends StatefulWidget {
  const _MoreButton({required this.onPressed});

  final Future<void> Function() onPressed;

  @override
  State<_MoreButton> createState() => _MoreButtonState();
}

class _MoreButtonState extends State<_MoreButton> {
  bool _isLoading = false;

  Future<void> _load() async {
    setState(() => _isLoading = true);
    await _showFailure(context, widget.onPressed);
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) => AppButton(
    label: SharedLocalizations.of(context).notificationsMore,
    variant: AppButtonVariant.secondary,
    isLoading: _isLoading,
    onPressed: _load,
  );
}
