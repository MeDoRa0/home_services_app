import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_request.dart';
import 'review.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) => SupabaseReviewRepository(Supabase.instance.client),
);

/// Reviews of providers, which nobody can change later. Methods throw only
/// `DataFailure`.
abstract interface class ReviewRepository {
  /// Newest first.
  Future<List<Review>> getForProvider(String providerId);

  /// Null when the customer has not reviewed the booking.
  Future<Review?> getForBooking(String bookingId);

  /// Only for the customer of a completed booking. Fails with
  /// `ALREADY_REVIEWED` the second time.
  Future<void> submit(
    String bookingId,
    ReviewRatings ratings, {
    String? comment,
  });

  /// Only for the provider of the review. Fails with `ALREADY_REPLIED` the
  /// second time.
  Future<void> reply(String reviewId, String body);
}

class SupabaseReviewRepository implements ReviewRepository {
  const SupabaseReviewRepository(this._client);

  static const _columns =
      'id, booking_id, provider_id, overall, quality, punctuality, '
      'professionalism, comment, reply, created_at';

  final SupabaseClient _client;

  @override
  Future<List<Review>> getForProvider(String providerId) =>
      guardRequest(() async {
        final rows = await _client
            .from('reviews')
            .select(_columns)
            .eq('provider_id', providerId)
            .order('created_at')
            .order('id');
        return rows.map(Review.fromJson).toList();
      });

  @override
  Future<Review?> getForBooking(String bookingId) => guardRequest(() async {
    final row = await _client
        .from('reviews')
        .select(_columns)
        .eq('booking_id', bookingId)
        .maybeSingle();
    return row == null ? null : Review.fromJson(row);
  });

  @override
  Future<void> submit(
    String bookingId,
    ReviewRatings ratings, {
    String? comment,
  }) => guardRequest(
    () => _client.rpc<void>(
      'submit_review',
      params: {
        'p_booking_id': bookingId,
        'p_overall': ratings.overall,
        'p_quality': ratings.quality,
        'p_punctuality': ratings.punctuality,
        'p_professionalism': ratings.professionalism,
        'p_comment': comment,
      },
    ),
  );

  @override
  Future<void> reply(String reviewId, String body) => guardRequest(
    () => _client.rpc<void>(
      'reply_review',
      params: {'p_review_id': reviewId, 'p_body': body},
    ),
  );
}
