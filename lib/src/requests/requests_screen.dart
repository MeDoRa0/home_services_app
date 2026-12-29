import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../home/categories.dart';
import '../l10n/l10n.dart';
import '../router/app_router.dart';
import '../widgets/async_view.dart';
import '../widgets/refreshable_list.dart';
import 'request_providers.dart';
import 'request_texts.dart';

class RequestsScreen extends ConsumerWidget {
  const RequestsScreen({super.key});

  static bool _isCurrent(ServiceRequest request) => switch (request.status) {
    RequestStatus.open || RequestStatus.booked => true,
    RequestStatus.completed ||
    RequestStatus.cancelled ||
    RequestStatus.expired => false,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.tabRequests),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.requestsCurrent),
              Tab(text: l10n.requestsPast),
            ],
          ),
        ),
        body: AsyncView(
          value: ref.watch(ownRequestsProvider),
          onRetry: () => ref.invalidate(ownRequestsProvider),
          builder: (requests) => TabBarView(
            children: [
              _RequestList(
                requests: requests.where(_isCurrent).toList(),
                empty: EmptyView(
                  icon: Icons.receipt_long_outlined,
                  title: l10n.requestsEmpty,
                  actionLabel: l10n.requestService,
                  onAction: () => context.push(AppRoutes.newRequest),
                ),
              ),
              _RequestList(
                requests: requests
                    .where((request) => !_isCurrent(request))
                    .toList(),
                empty: EmptyView(
                  icon: Icons.history,
                  title: l10n.requestsPastEmpty,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RequestList extends ConsumerWidget {
  const _RequestList({required this.requests, required this.empty});

  final List<ServiceRequest> requests;
  final Widget empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The names are a detail here, so the list does not wait for them.
    final categories = ref.watch(categoriesProvider).value ?? const [];
    return RefreshableList(
      onRefresh: () => ref.refresh(ownRequestsProvider.future),
      empty: empty,
      children: [
        for (final request in requests)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.md),
            child: _RequestCard(
              request: request,
              category: categories
                  .where((category) => category.id == request.categoryId)
                  .firstOrNull,
            ),
          ),
      ],
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request, required this.category});

  final ServiceRequest request;

  /// Null while the names load, or when the service is no longer offered.
  final ServiceCategory? category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: () => context.push(AppRoutes.request(request.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            categoryIcon(category?.icon ?? ''),
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Text(
                      category?.nameIn(Localizations.localeOf(context)) ??
                          context.l10n.requestUnknownCategory,
                      style: theme.textTheme.titleMedium,
                    ),
                    RequestStatusBadge(status: request.status),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  request.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  requestWindowText(context, request),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
