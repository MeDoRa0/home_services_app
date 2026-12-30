import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';

/// The rating and the number of completed requests, or a badge for a provider
/// who has neither yet.
class ProviderReputation extends StatelessWidget {
  ProviderReputation({super.key, required ProviderSummary provider})
    : isNew = provider.isNew,
      rating = provider.rating,
      reviewsCount = provider.reviewsCount,
      completedCount = provider.completedCount;

  /// Of the provider who made [offer].
  ProviderReputation.ofOffer(ReceivedOffer offer, {super.key})
    : isNew = offer.isNew,
      rating = offer.rating,
      reviewsCount = offer.reviewsCount,
      completedCount = offer.completedCount;

  final bool isNew;

  /// Null when nobody has reviewed the provider.
  final double? rating;
  final int reviewsCount;
  final int completedCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (isNew) {
      return StatusBadge(label: l10n.providerNew, tone: StatusTone.warning);
    }
    final rating = this.rating;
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
            Text(l10n.providerReviews(reviewsCount)),
          ],
        ),
        Text(l10n.providerCompleted(completedCount)),
      ],
    );
  }
}
