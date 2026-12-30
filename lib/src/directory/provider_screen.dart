import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../reviews/review_card.dart';
import '../widgets/async_view.dart';
import 'directory_providers.dart';
import 'provider_reputation.dart';

/// A provider's public page. It has no way to book or negotiate, because both
/// always start from a request.
class ProviderScreen extends ConsumerWidget {
  const ProviderScreen({super.key, required this.providerId});

  final String providerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = providerDetailsProvider(providerId);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.providerTitle)),
      body: SafeArea(
        child: AsyncView(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          builder: (details) => _ProviderBody(details: details),
        ),
      ),
    );
  }
}

class _ProviderBody extends ConsumerWidget {
  const _ProviderBody({required this.details});

  final ProviderDetails details;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final directory = ref.watch(providerDirectoryRepositoryProvider);
    Widget section(String title, Widget child) => Padding(
      padding: const EdgeInsetsDirectional.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
      children: [
        Text(details.fullName, style: textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ProviderReputation(provider: details),
        ),
        section(l10n.providerAbout, Text(details.bio)),
        section(l10n.categoriesTitle, _Names(items: details.categories)),
        section(
          l10n.providerAreas,
          Text(
            sortedByName(
              details.areas,
              locale,
            ).map((area) => area.nameIn(locale)).join(l10n.listSeparator),
          ),
        ),
        section(
          l10n.providerPortfolio,
          details.portfolio.isEmpty
              ? Text(l10n.providerPortfolioEmpty)
              : PhotoGrid(
                  urls: [
                    for (final image in details.portfolio)
                      directory.imageUrl(image),
                  ],
                ),
        ),
        section(
          l10n.providerReviewsTitle,
          ProviderReviews(providerId: details.id),
        ),
      ],
    );
  }
}

class _Names extends StatelessWidget {
  const _Names({required this.items});

  final List<CatalogItem> items;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final item in sortedByName(items, locale))
          StatusBadge(label: item.nameIn(locale), tone: StatusTone.neutral),
      ],
    );
  }
}
