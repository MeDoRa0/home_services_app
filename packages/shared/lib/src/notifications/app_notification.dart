/// The app that a notification is for. A user of both apps has both kinds.
enum NotificationAudience { customer, provider }

enum NotificationType {
  offerReceived('offer_received'),
  requestNeedsNewTime('request_needs_new_time'),
  requestExpiredNoOffers('request_expired_no_offers'),
  requestExpiredNoAgreement('request_expired_no_agreement'),
  requestExpiredNoNewTime('request_expired_no_new_time'),
  bookingStatusChanged('booking_status_changed'),
  completionRequested('completion_requested'),
  bookingCancelled('booking_cancelled'),
  requestAvailable('request_available'),
  offerClosed('offer_closed'),
  requestReopened('request_reopened'),
  bookingConfirmed('booking_confirmed'),
  customerNotDone('customer_not_done'),
  accountVerified('account_verified'),
  accountRejected('account_rejected'),
  reviewReceived('review_received'),
  debtLimitReached('debt_limit_reached'),
  proposalReceived('proposal_received'),
  proposalAccepted('proposal_accepted'),
  negotiationEnded('negotiation_ended'),
  messageReceived('message_received'),

  /// A type added to the server after this version of the app. It is kept, so
  /// the list still matches the unread count, and needs a general text.
  unknown(null);

  const NotificationType(this.code);

  factory NotificationType.fromCode(String code) =>
      values.firstWhere((type) => type.code == code, orElse: () => unknown);

  /// The value in the database.
  final String? code;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.audience,
    required this.type,
    this.data = const {},
    this.isRead = false,
    required this.createdAt,
  });

  AppNotification.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      audience = NotificationAudience.values.byName(json['audience'] as String),
      type = NotificationType.fromCode(json['type'] as String),
      data = json['data'] as Map<String, dynamic>,
      isRead = json['read_at'] != null,
      createdAt = DateTime.parse(json['created_at'] as String).toUtc();

  final String id;
  final NotificationAudience audience;
  final NotificationType type;

  /// The ids needed to open what the notification is about.
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime createdAt;
}
