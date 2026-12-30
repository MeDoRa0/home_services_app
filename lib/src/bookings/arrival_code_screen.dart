import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../widgets/async_view.dart';
import '../widgets/countdown.dart';
import 'booking_providers.dart';
import 'booking_texts.dart';

/// Shows the code that proves the arrival, while the provider is on the way.
class ArrivalCodeScreen extends ConsumerWidget {
  const ArrivalCodeScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = bookingProvider(bookingId);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.arrivalCodeTitle)),
      body: SafeArea(
        child: AsyncView(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          builder: (booking) => booking.status == BookingStatus.onTheWay
              ? _Code(bookingId: bookingId)
              : EmptyView(
                  icon: booking.status == BookingStatus.cancelled
                      ? Icons.cancel_outlined
                      : Icons.check_circle_outline,
                  title: bookingStatusText(l10n, booking.status),
                  actionLabel: l10n.backToBooking,
                  onAction: () => context.pop(),
                ),
        ),
      ),
    );
  }
}

class _Code extends ConsumerWidget {
  const _Code({required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = arrivalCodeProvider(bookingId);
    return switch (ref.watch(provider)) {
      // The last code is hidden too: the server may have replaced it already.
      AsyncValue(:final error?, isLoading: false) => ErrorView(
        message: failureMessage(SharedLocalizations.of(context), error),
        onRetry: () => ref.invalidate(provider),
      ),
      AsyncValue(:final value?) => _CodeView(shown: value),
      _ => const LoadingView(),
    };
  }
}

class _CodeView extends StatelessWidget {
  const _CodeView({required this.shown});

  static const _qrSize = 240.0;

  final ShownArrivalCode shown;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final (:code, :renewsAt) = shown;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
        child: Column(
          spacing: AppSpacing.lg,
          children: [
            Text(l10n.arrivalCodeHint, textAlign: TextAlign.center),
            QrImageView(
              data: code,
              size: _qrSize,
              backgroundColor: Colors.white,
              semanticsLabel: l10n.arrivalCodeTitle,
            ),
            FittedBox(
              child: Text(
                // In two halves, which are easier to read out.
                '${code.substring(0, 4)} ${code.substring(4)}',
                textDirection: TextDirection.ltr,
                style: theme.textTheme.displaySmall,
              ),
            ),
            Countdown(
              until: renewsAt,
              builder: (left) => Text(
                l10n.arrivalCodeRenews(formatCountdown(left)),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
