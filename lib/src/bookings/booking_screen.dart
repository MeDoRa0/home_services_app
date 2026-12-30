import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../requests/cancel_sheet.dart';
import '../reviews/booking_review.dart';
import '../reviews/review_providers.dart';
import '../router/app_router.dart';
import '../widgets/async_view.dart';
import '../widgets/refreshable_list.dart';
import 'booking_providers.dart';
import 'booking_texts.dart';
import 'completion_question.dart';

/// Follows a booking until it ends. It is above its request.
class BookingScreen extends ConsumerWidget {
  const BookingScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = bookingProvider(bookingId);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.bookingTitle)),
      body: SafeArea(
        child: AsyncView(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          builder: (booking) => _BookingBody(booking: booking),
        ),
      ),
    );
  }
}

class _BookingBody extends ConsumerWidget {
  const _BookingBody({required this.booking});

  final Booking booking;

  bool get _canCancel => switch (booking.status) {
    BookingStatus.confirmed ||
    BookingStatus.onTheWay ||
    BookingStatus.arrived ||
    BookingStatus.inProgress => true,
    BookingStatus.awaitingConfirmation ||
    BookingStatus.completed ||
    BookingStatus.cancelled => false,
  };

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final repository = ref.read(bookingRepositoryProvider);
    final isCancelled = await showCancelSheet(
      context,
      question: l10n.bookingCancelReason,
      notice: _FeeNotice(bookingId: booking.id),
      onCancel: (reason, note) async {
        try {
          await repository.cancelAsCustomer(booking.id, reason, note: note);
        } finally {
          // Also after a failure: the provider may have changed the status.
          if (context.mounted) refreshAfterBookingStep(ref, booking);
        }
      },
    );
    if (!isCancelled || !context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.bookingCancelled)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return RefreshableList(
      onRefresh: () {
        ref.invalidate(bookingReviewProvider(booking.id));
        return ref.refresh(bookingProvider(booking.id).future);
      },
      children: [
        _ProviderTile(booking: booking),
        const SizedBox(height: AppSpacing.lg),
        ...switch (booking.status) {
          BookingStatus.onTheWay => [
            _ArrivalCodePrompt(bookingId: booking.id),
            const SizedBox(height: AppSpacing.lg),
          ],
          BookingStatus.awaitingConfirmation => [
            CompletionQuestion(booking: booking),
            const SizedBox(height: AppSpacing.lg),
          ],
          BookingStatus.completed => [
            BookingReview(bookingId: booking.id),
            const SizedBox(height: AppSpacing.lg),
          ],
          _ => const [],
        },
        if (booking.status == BookingStatus.cancelled)
          _Cancellation(booking: booking)
        else
          StatusTimeline(steps: _timelineSteps(context)),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TermsSummary(
                terms: booking.terms,
                cancellationFeePiasters: booking.cancellationFeePiasters,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.bookingPaymentValue(
                  paymentMethodText(l10n, booking.paymentMethod),
                ),
              ),
            ],
          ),
        ),
        if (!booking.isEnded) ...[
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: l10n.bookingChat,
            icon: Icons.chat_outlined,
            variant: AppButtonVariant.secondary,
            onPressed: () =>
                context.push(AppRoutes.chat(booking.negotiationId)),
          ),
        ],
        if (_canCancel) ...[
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: l10n.bookingCancel,
            icon: Icons.close,
            variant: AppButtonVariant.secondary,
            onPressed: () => _cancel(context, ref),
          ),
        ],
      ],
    );
  }

  List<TimelineStep> _timelineSteps(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    return [
      for (final step in BookingStatus.values)
        if (step != BookingStatus.cancelled)
          TimelineStep(
            title: bookingStatusText(l10n, step),
            subtitle: step == BookingStatus.confirmed
                ? l10n.bookingAppointment(
                    formatCairoDateTime(booking.terms.arrivalAt, locale),
                  )
                : null,
            state: switch (step.index.compareTo(booking.status.index)) {
              < 0 => TimelineStepState.done,
              // Nothing follows the last step.
              0 when booking.isEnded => TimelineStepState.done,
              0 => TimelineStepState.current,
              _ => TimelineStepState.upcoming,
            },
          ),
    ];
  }
}

class _ProviderTile extends StatelessWidget {
  const _ProviderTile({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push(AppRoutes.provider(booking.providerId)),
      child: Row(
        children: [
          const Icon(Icons.engineering_outlined),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              booking.providerName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Icon(Icons.chevron_right, semanticLabel: context.l10n.providerTitle),
        ],
      ),
    );
  }
}

class _ArrivalCodePrompt extends StatelessWidget {
  const _ArrivalCodePrompt({required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Text(l10n.arrivalCodePrompt),
          AppButton(
            label: l10n.arrivalCodeShow,
            icon: Icons.qr_code,
            onPressed: () => context.push(AppRoutes.arrivalCode(bookingId)),
          ),
        ],
      ),
    );
  }
}

class _Cancellation extends StatelessWidget {
  const _Cancellation({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isAbsent =
        booking.cancelReason == ProviderCancelReason.customerAbsent.code;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatusBadge(
              label: l10n.bookingCancelled,
              tone: StatusTone.danger,
            ),
          ),
          Text(switch (booking.cancelledBy) {
            BookingSide.provider when isAbsent => l10n.bookingCancelledAbsent,
            BookingSide.provider => l10n.bookingCancelledByProvider,
            _ => l10n.bookingCancelledByCustomer,
          }),
          AppButton(
            label: l10n.backToRequest,
            variant: AppButtonVariant.secondary,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}

/// Tells the customer about the call-out fee, also when the provider arrives
/// while the sheet is open.
class _FeeNotice extends ConsumerWidget {
  const _FeeNotice({required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final booking = ref.watch(bookingProvider(bookingId)).value;
    if (booking == null || booking.cancellationFeePiasters == 0) {
      return const SizedBox.shrink();
    }
    final hasArrived = booking.status.index >= BookingStatus.arrived.index;
    return Text(
      hasArrived
          ? l10n.bookingCancelFee(
              formatPiasters(
                booking.cancellationFeePiasters,
                Localizations.localeOf(context),
              ),
            )
          : l10n.bookingCancelFree,
    );
  }
}
