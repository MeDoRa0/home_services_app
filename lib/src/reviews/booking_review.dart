import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../router/app_router.dart';
import '../widgets/async_view.dart';
import 'review_card.dart';
import 'review_providers.dart';

/// Asks for the review of a completed booking, or shows the one that the
/// customer wrote.
class BookingReview extends ConsumerWidget {
  const BookingReview({super.key, required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = bookingReviewProvider(bookingId);
    return AsyncView(
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      builder: (review) => review == null
          ? AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.md,
                children: [
                  Text(l10n.reviewPrompt),
                  AppButton(
                    label: l10n.reviewWrite,
                    icon: Icons.star_outline,
                    onPressed: () => context.push(AppRoutes.review(bookingId)),
                  ),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                Text(
                  l10n.reviewOwn,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                ReviewCard(review: review),
              ],
            ),
    );
  }
}
