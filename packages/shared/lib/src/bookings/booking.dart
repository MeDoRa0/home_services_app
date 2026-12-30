import '../offers/terms.dart';

enum BookingStatus {
  confirmed('confirmed'),
  onTheWay('on_the_way'),
  arrived('arrived'),
  inProgress('in_progress'),
  awaitingConfirmation('awaiting_confirmation'),
  completed('completed'),
  cancelled('cancelled');

  const BookingStatus(this.code);

  factory BookingStatus.fromCode(String code) =>
      values.firstWhere((status) => status.code == code);

  /// The value in the database.
  final String code;
}

/// How the customer pays the provider, outside the app.
enum PaymentMethod { cash, instapay }

enum BookingSide { customer, provider }

/// Why a provider cancels a booking. A customer has `CustomerCancelReason`.
enum ProviderCancelReason {
  emergency('emergency'),
  health('health'),
  cannotReach('cannot_reach'),
  timeMisjudged('time_misjudged'),

  /// Only on the way, and `BookingRules.absentWait` after the appointment.
  customerAbsent('customer_absent'),
  other('other');

  const ProviderCancelReason(this.code);

  /// The value in the database.
  final String code;
}

/// A confirmed agreement between a customer and a provider. Times are in UTC.
class Booking {
  const Booking({
    required this.id,
    required this.requestId,
    required this.negotiationId,
    required this.categoryId,
    required this.areaId,
    required this.providerId,
    required this.customerName,
    required this.providerName,
    required this.terms,
    required this.cancellationFeePiasters,
    required this.paymentMethod,
    this.status = BookingStatus.confirmed,
    this.completionRequestedAt,
    this.customerSaidDone,
    this.cancelledBy,
    this.cancelReason,
  });

  Booking.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      requestId = json['request_id'] as String,
      negotiationId = json['negotiation_id'] as String,
      categoryId = json['category_id'] as String,
      areaId = json['area_id'] as String,
      providerId = json['provider_id'] as String,
      customerName = json['customer_name'] as String,
      providerName = json['provider_name'] as String,
      terms = Terms(
        pricePiasters: json['price_piasters'] as int,
        arrivalAt: DateTime.parse(json['appointment_at'] as String).toUtc(),
        depositPiasters: json['deposit_piasters'] as int,
      ),
      cancellationFeePiasters = json['cancellation_fee_piasters'] as int,
      paymentMethod = PaymentMethod.values.byName(
        json['payment_method'] as String,
      ),
      status = BookingStatus.fromCode(json['status'] as String),
      completionRequestedAt = switch (json['completion_requested_at']) {
        final String value => DateTime.parse(value).toUtc(),
        _ => null,
      },
      customerSaidDone = json['customer_said_done'] as bool?,
      cancelledBy = switch (json['cancelled_by']) {
        final String value => BookingSide.values.byName(value),
        _ => null,
      },
      cancelReason = json['cancel_reason'] as String?;

  final String id;
  final String requestId;

  /// Its chat stays open until the booking ends.
  final String negotiationId;
  final String categoryId;
  final String areaId;
  final String providerId;
  final String customerName;
  final String providerName;
  final Terms terms;

  /// What the customer owes when cancelling after the provider has arrived.
  final int cancellationFeePiasters;
  final PaymentMethod paymentMethod;
  final BookingStatus status;

  /// When the provider finished the work. Null before that, and again when the
  /// provider goes back to work.
  final DateTime? completionRequestedAt;

  /// The customer's answer to [completionRequestedAt], or null without one.
  final bool? customerSaidDone;

  /// Null unless [status] is cancelled.
  final BookingSide? cancelledBy;

  /// The code of a `CustomerCancelReason` or a [ProviderCancelReason],
  /// depending on [cancelledBy].
  final String? cancelReason;

  /// Whether nothing can change any more, and the chat is closed.
  bool get isEnded => switch (status) {
    BookingStatus.completed || BookingStatus.cancelled => true,
    _ => false,
  };
}

/// How long the server waits in some steps of a booking.
class BookingRules {
  const BookingRules({
    required this.completionTimeout,
    required this.absentWait,
    required this.arrivalCodeLifetime,
  });

  /// From `Booking.completionRequestedAt` until the booking completes by
  /// itself.
  final Duration completionTimeout;

  /// From the appointment until the provider can say that the customer is
  /// absent.
  final Duration absentWait;

  /// How long an [ArrivalCode] works. Counting from the moment it arrives
  /// does not depend on the clock of the phone, unlike its `expiresAt`.
  final Duration arrivalCodeLifetime;
}

/// Proves to the provider's app that the provider is with the customer.
class ArrivalCode {
  const ArrivalCode({required this.code, required this.expiresAt});

  ArrivalCode.fromJson(Map<String, dynamic> json)
    : code = json['code'] as String,
      expiresAt = DateTime.parse(json['expires_at'] as String).toUtc();

  /// Eight digits.
  final String code;
  final DateTime expiresAt;
}
