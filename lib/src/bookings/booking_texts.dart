import 'package:shared/shared.dart';

import '../l10n/customer_localizations.dart';

String bookingStatusText(CustomerLocalizations l10n, BookingStatus status) =>
    switch (status) {
      BookingStatus.confirmed => l10n.bookingConfirmed,
      BookingStatus.onTheWay => l10n.bookingOnTheWay,
      BookingStatus.arrived => l10n.bookingArrived,
      BookingStatus.inProgress => l10n.bookingInProgress,
      BookingStatus.awaitingConfirmation => l10n.bookingAwaitingConfirmation,
      BookingStatus.completed => l10n.bookingCompleted,
      BookingStatus.cancelled => l10n.bookingCancelled,
    };

String paymentMethodText(CustomerLocalizations l10n, PaymentMethod method) =>
    switch (method) {
      PaymentMethod.cash => l10n.paymentCash,
      PaymentMethod.instapay => l10n.paymentInstapay,
    };
