import '../l10n/shared_localizations.dart';
import 'app_notification.dart';

String notificationText(
  SharedLocalizations l10n,
  NotificationType type,
) => switch (type) {
  NotificationType.offerReceived => l10n.notificationOfferReceived,
  NotificationType.requestNeedsNewTime => l10n.notificationRequestNeedsNewTime,
  NotificationType.requestExpiredNoOffers =>
    l10n.notificationRequestExpiredNoOffers,
  NotificationType.requestExpiredNoAgreement =>
    l10n.notificationRequestExpiredNoAgreement,
  NotificationType.requestExpiredNoNewTime =>
    l10n.notificationRequestExpiredNoNewTime,
  NotificationType.bookingStatusChanged =>
    l10n.notificationBookingStatusChanged,
  NotificationType.completionRequested => l10n.notificationCompletionRequested,
  NotificationType.bookingCancelled => l10n.notificationBookingCancelled,
  NotificationType.requestAvailable => l10n.notificationRequestAvailable,
  NotificationType.offerClosed => l10n.notificationOfferClosed,
  NotificationType.requestReopened => l10n.notificationRequestReopened,
  NotificationType.bookingConfirmed => l10n.notificationBookingConfirmed,
  NotificationType.customerNotDone => l10n.notificationCustomerNotDone,
  NotificationType.accountVerified => l10n.notificationAccountVerified,
  NotificationType.accountRejected => l10n.notificationAccountRejected,
  NotificationType.reviewReceived => l10n.notificationReviewReceived,
  NotificationType.debtLimitReached => l10n.notificationDebtLimitReached,
  NotificationType.proposalReceived => l10n.notificationProposalReceived,
  NotificationType.proposalAccepted => l10n.notificationProposalAccepted,
  NotificationType.negotiationEnded => l10n.notificationNegotiationEnded,
  NotificationType.messageReceived => l10n.notificationMessageReceived,
  NotificationType.unknown => l10n.notificationUnknown,
};
