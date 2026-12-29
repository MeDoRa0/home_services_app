import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';

/// The rating and the number of completed requests, or a badge for a provider
/// who has neither yet.
class ProviderReputation extends StatelessWidget {
  const ProviderReputation({super.key, required this.provider});

  final ProviderSummary provider;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (provider.isNew) {
      return StatusBadge(label: l10n.providerNew, tone: StatusTone.warning);
    }
    final rating = provider.rating;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            if (rating != null) ...[
              StarRating(value: rating),
              // The stars already say it to a screen reader.
              ExcludeSemantics(child: Text(rating.toStringAsFixed(1))),
            ],
            Text(l10n.providerReviews(provider.reviewsCount)),
          ],
        ),
        Text(l10n.providerCompleted(provider.completedCount)),
      ],
    );
  }
}
