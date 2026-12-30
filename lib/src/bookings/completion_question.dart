import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../widgets/countdown.dart';
import 'booking_providers.dart';

/// Asks whether the service is done. The booking completes by itself after a
/// while, also when the answer is no.
class CompletionQuestion extends ConsumerStatefulWidget {
  const CompletionQuestion({super.key, required this.booking});

  final Booking booking;

  @override
  ConsumerState<CompletionQuestion> createState() => _CompletionQuestionState();
}

class _CompletionQuestionState extends ConsumerState<CompletionQuestion> {
  /// The answer that is being sent.
  bool? _sending;

  Future<void> _answer(bool isDone) async {
    final booking = widget.booking;
    setState(() => _sending = isDone);
    await runOrShowFailure(
      context,
      () => ref
          .read(bookingRepositoryProvider)
          .answerCompletion(booking.id, isDone: isDone),
    );
    if (!mounted) return;
    setState(() => _sending = null);
    // Also after a failure: it may have completed in the meantime.
    refreshAfterBookingStep(ref, booking);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final booking = widget.booking;
    // The time left is a detail here, so the question does not wait for it.
    final timeout = ref.watch(bookingRulesProvider).value?.completionTimeout;
    final requestedAt = booking.completionRequestedAt;
    final isIdle = _sending == null;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Text(
            l10n.completionQuestion,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (timeout != null && requestedAt != null)
            Countdown(
              until: requestedAt.add(timeout),
              longest: timeout,
              builder: (left) => Text(
                left == Duration.zero
                    ? l10n.completionClosing
                    : l10n.completionTimeLeft(formatCountdown(left)),
              ),
            ),
          Text(
            booking.customerSaidDone == false
                ? l10n.completionNotDoneSent
                : l10n.completionNotDoneHint,
          ),
          AppButton(
            label: l10n.completionYes,
            isLoading: _sending == true,
            onPressed: isIdle ? () => _answer(true) : null,
          ),
          if (booking.customerSaidDone != false)
            AppButton(
              label: l10n.completionNo,
              variant: AppButtonVariant.secondary,
              isLoading: _sending == false,
              onPressed: isIdle ? () => _answer(false) : null,
            ),
        ],
      ),
    );
  }
}
