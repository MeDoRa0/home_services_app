/// The stars that a customer gives, each from 1 to 5.
class ReviewRatings {
  const ReviewRatings({
    required this.overall,
    required this.quality,
    required this.punctuality,
    required this.professionalism,
  });

  ReviewRatings.fromJson(Map<String, dynamic> json)
    : overall = json['overall'] as int,
      quality = json['quality'] as int,
      punctuality = json['punctuality'] as int,
      professionalism = json['professionalism'] as int;

  final int overall;
  final int quality;
  final int punctuality;
  final int professionalism;
}

/// A customer's review of a completed booking. It does not name the customer,
/// because everyone reads it. Times are in UTC.
class Review {
  const Review({
    required this.id,
    required this.bookingId,
    required this.providerId,
    required this.ratings,
    this.comment,
    this.reply,
    required this.createdAt,
  });

  Review.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      bookingId = json['booking_id'] as String,
      providerId = json['provider_id'] as String,
      ratings = ReviewRatings.fromJson(json),
      comment = json['comment'] as String?,
      reply = json['reply'] as String?,
      createdAt = DateTime.parse(json['created_at'] as String).toUtc();

  final String id;
  final String bookingId;
  final String providerId;
  final ReviewRatings ratings;
  final String? comment;

  /// The provider's only answer, or null without one.
  final String? reply;
  final DateTime createdAt;
}
