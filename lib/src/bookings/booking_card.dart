import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../router/app_router.dart';
import '../widgets/async_view.dart';
import 'booking_providers.dart';
import 'booking_texts.dart';

/// The way from a request to its last booking. Nothing without a booking.
class BookingCard extends ConsumerWidget {
  const BookingCard({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final idProvider = requestBookingIdProvider(requestId);
    return AsyncView(
      value: ref.watch(idProvider),
      onRetry: () => ref.invalidate(idProvider),
      builder: (id) {
        if (id == null) return const SizedBox.shrink();
        final provider = bookingProvider(id);
        return AsyncView(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          builder: (booking) => _Summary(booking: booking),
        );
      },
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Text(
            l10n.bookingWith(booking.providerName),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(bookingStatusText(l10n, booking.status)),
          AppButton(
            label: booking.isEnded ? l10n.bookingDetails : l10n.bookingFollow,
            variant: booking.isEnded
                ? AppButtonVariant.secondary
                : AppButtonVariant.primary,
            onPressed: () => context.push(AppRoutes.booking(booking.id)),
          ),
        ],
      ),
    );
  }
}
