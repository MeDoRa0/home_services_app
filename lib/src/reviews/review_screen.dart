import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import 'review_providers.dart';

/// The most that the server accepts.
const _maxCommentLength = 1000;

/// Writes the only review of a completed booking. It is above the booking.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  final _comment = TextEditingController();
  int? _overall;
  int? _quality;
  int? _punctuality;
  int? _professionalism;
  bool _isSending = false;

  /// Null until every item has its stars.
  ReviewRatings? get _ratings =>
      switch ((_overall, _quality, _punctuality, _professionalism)) {
        (
          final overall?,
          final quality?,
          final punctuality?,
          final professionalism?,
        ) =>
          ReviewRatings(
            overall: overall,
            quality: quality,
            punctuality: punctuality,
            professionalism: professionalism,
          ),
        _ => null,
      };

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send(ReviewRatings ratings) async {
    setState(() => _isSending = true);
    DataFailure? failure;
    try {
      await ref
          .read(reviewRepositoryProvider)
          .submit(widget.bookingId, ratings, comment: _comment.text);
    } on DataFailure catch (error) {
      failure = error;
    }
    if (!mounted) return;
    setState(() => _isSending = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          failure == null
              ? context.l10n.reviewSent
              : failureMessage(SharedLocalizations.of(context), failure),
        ),
      ),
    );
    // It was already sent when the answer to the first try was lost. After
    // any other failure the customer can try again here.
    if (failure == null || failure.code == 'ALREADY_REVIEWED') {
      ref.invalidate(bookingReviewProvider(widget.bookingId));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ratings = _ratings;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.reviewTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              Text(l10n.reviewHint),
              AbsorbPointer(
                absorbing: _isSending,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.md,
                  children: [
                    _StarsField(
                      label: l10n.reviewOverall,
                      stars: _overall,
                      onChanged: (stars) => setState(() => _overall = stars),
                    ),
                    _StarsField(
                      label: l10n.reviewQuality,
                      stars: _quality,
                      onChanged: (stars) => setState(() => _quality = stars),
                    ),
                    _StarsField(
                      label: l10n.reviewPunctuality,
                      stars: _punctuality,
                      onChanged: (stars) =>
                          setState(() => _punctuality = stars),
                    ),
                    _StarsField(
                      label: l10n.reviewProfessionalism,
                      stars: _professionalism,
                      onChanged: (stars) =>
                          setState(() => _professionalism = stars),
                    ),
                  ],
                ),
              ),
              AppTextField(
                label: l10n.reviewComment,
                controller: _comment,
                maxLines: 4,
                enabled: !_isSending,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(_maxCommentLength),
                ],
              ),
              Text(
                l10n.reviewFinal,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              AppButton(
                label: l10n.reviewSend,
                isLoading: _isSending,
                onPressed: ratings == null ? null : () => _send(ratings),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StarsField extends StatelessWidget {
  const _StarsField({
    required this.label,
    required this.stars,
    required this.onChanged,
  });

  final String label;

  /// Null before the customer chooses.
  final int? stars;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    // A screen reader says the label before the stars.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Text(label, style: Theme.of(context).textTheme.titleSmall),
          ),
          StarRating(value: (stars ?? 0).toDouble(), onChanged: onChanged),
        ],
      ),
    );
  }
}
