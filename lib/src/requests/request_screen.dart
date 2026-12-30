import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../addresses/address_providers.dart';
import '../addresses/addresses_screen.dart';
import '../home/categories.dart';
import '../l10n/l10n.dart';
import '../negotiations/negotiation_providers.dart';
import '../negotiations/offers_section.dart';
import '../widgets/async_view.dart';
import '../widgets/refreshable_list.dart';
import 'cancel_request_sheet.dart';
import 'request_providers.dart';
import 'request_texts.dart';

class RequestScreen extends ConsumerWidget {
  const RequestScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = requestDetailsProvider(requestId);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.requestDetailsTitle)),
      body: SafeArea(
        child: AsyncView(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          builder: (details) => _RequestBody(details: details),
        ),
      ),
    );
  }
}

class _RequestBody extends ConsumerWidget {
  const _RequestBody({required this.details});

  final RequestDetails details;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final request = details.request;
    final isOpen = request.status == RequestStatus.open;
    // The names are a detail here, so the page does not wait for them.
    final category = ref
        .watch(categoriesProvider)
        .value
        ?.where((category) => category.id == request.categoryId)
        .firstOrNull;
    final area = ref
        .watch(areasProvider)
        .value
        ?.where((area) => area.id == details.address.areaId)
        .firstOrNull;

    return RefreshableList(
      onRefresh: () {
        ref.invalidate(requestPhotosProvider(request.id));
        ref.invalidate(offerBoardProvider(request.id));
        return ref.refresh(requestDetailsProvider(request.id).future);
      },
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            Text(
              category?.nameIn(locale) ?? l10n.requestUnknownCategory,
              style: theme.textTheme.headlineSmall,
            ),
            RequestStatusBadge(status: request.status),
          ],
        ),
        if (isOpen) ...[
          const SizedBox(height: AppSpacing.sm),
          OffersSection(requestId: request.id),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Detail(
                label: l10n.requestDescription,
                value: request.description,
              ),
              _Detail(
                label: l10n.requestWindow,
                value: requestWindowText(context, request),
              ),
              _Detail(
                label: l10n.requestAddress,
                value: addressSummary(
                  l10n,
                  details.address,
                  areaName: area?.nameIn(locale),
                ),
              ),
              _Detail(
                label: l10n.requestCreatedAt,
                value: formatCairoDateTime(request.createdAt, locale),
                isLast: true,
              ),
            ],
          ),
        ),
        if (details.mediaPaths.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          Text(l10n.photosTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          AsyncView(
            value: ref.watch(requestPhotosProvider(request.id)),
            onRetry: () => ref.invalidate(requestPhotosProvider(request.id)),
            builder: (urls) => PhotoGrid(urls: urls),
          ),
        ],
        if (isOpen) ...[
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: l10n.requestCancel,
            icon: Icons.close,
            variant: AppButtonVariant.secondary,
            onPressed: () => showCancelRequestSheet(context, request.id),
          ),
        ],
      ],
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.only(bottom: isLast ? 0 : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
