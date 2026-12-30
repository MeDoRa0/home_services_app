import 'terms.dart';

/// An offer stays active during a negotiation, and is accepted when the
/// booking is confirmed.
enum OfferStatus { active, accepted, withdrawn, closed }

/// What both sides see of an offer. Times are in UTC.
sealed class Offer {
  const Offer({
    required this.id,
    required this.terms,
    required this.cancellationFeePiasters,
    this.status = OfferStatus.active,
    required this.createdAt,
  });

  Offer._fromJson(Map<String, dynamic> json, {required this.id})
    : terms = Terms.fromJson(json),
      cancellationFeePiasters = json['cancellation_fee_piasters'] as int,
      status = OfferStatus.values.byName(json['status'] as String),
      createdAt = DateTime.parse(json['created_at'] as String).toUtc();

  final String id;
  final Terms terms;

  /// What the customer owes when cancelling after the provider has arrived. It
  /// is not negotiated.
  final int cancellationFeePiasters;
  final OfferStatus status;
  final DateTime createdAt;
}

/// An offer on the signed-in customer's request.
class ReceivedOffer extends Offer {
  const ReceivedOffer({
    required super.id,
    required super.terms,
    required super.cancellationFeePiasters,
    super.status,
    required super.createdAt,
    required this.providerId,
    required this.providerName,
    this.rating,
    this.reviewsCount = 0,
    this.completedCount = 0,
    this.isNew = false,
  });

  ReceivedOffer.fromJson(super.json)
    : providerId = json['provider_id'] as String,
      providerName = json['provider_name'] as String,
      rating = (json['rating'] as num?)?.toDouble(),
      reviewsCount = json['reviews_count'] as int,
      completedCount = json['completed_count'] as int,
      isNew = json['is_new'] as bool,
      super._fromJson(id: json['offer_id'] as String);

  final String providerId;
  final String providerName;

  /// Null when nobody has reviewed the provider.
  final double? rating;
  final int reviewsCount;
  final int completedCount;
  final bool isNew;
}

/// An offer that the signed-in provider made. The request itself may not be
/// readable any more.
class OwnOffer extends Offer {
  const OwnOffer({
    required super.id,
    required super.terms,
    required super.cancellationFeePiasters,
    super.status,
    required super.createdAt,
    required this.requestId,
    required this.categoryId,
    required this.areaId,
  });

  OwnOffer.fromJson(super.json)
    : requestId = json['request_id'] as String,
      categoryId = json['category_id'] as String,
      areaId = json['area_id'] as String,
      super._fromJson(id: json['id'] as String);

  final String requestId;
  final String categoryId;
  final String areaId;
}
