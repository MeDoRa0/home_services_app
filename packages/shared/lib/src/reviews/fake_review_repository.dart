import '../data/data_failure.dart';
import '../data/fake_requests.dart';
import 'review.dart';
import 'review_repository.dart';

/// An in-memory [ReviewRepository] for tests.
class FakeReviewRepository with FakeRequests implements ReviewRepository {
  FakeReviewRepository({List<Review> reviews = const []})
    : reviews = [...reviews];

  /// Newest first.
  final List<Review> reviews;

  @override
  Future<List<Review>> getForProvider(String providerId) async {
    await request();
    return [
      for (final review in reviews)
        if (review.providerId == providerId) review,
    ];
  }

  @override
  Future<Review?> getForBooking(String bookingId) async {
    await request();
    return reviews.where((item) => item.bookingId == bookingId).firstOrNull;
  }

  @override
  Future<void> submit(
    String bookingId,
    ReviewRatings ratings, {
    String? comment,
  }) async {
    await request();
    if (reviews.any((item) => item.bookingId == bookingId)) {
      throw const DataFailure('ALREADY_REVIEWED');
    }
    reviews.insert(
      0,
      Review(
        id: 'review-${reviews.length + 1}',
        bookingId: bookingId,
        providerId: 'provider-1',
        ratings: ratings,
        comment: comment,
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<void> reply(String reviewId, String body) async {
    await request();
    final index = reviews.indexWhere((item) => item.id == reviewId);
    if (index < 0) throw const DataFailure('NOT_FOUND');
    final old = reviews[index];
    if (old.reply != null) throw const DataFailure('ALREADY_REPLIED');
    reviews[index] = Review(
      id: old.id,
      bookingId: old.bookingId,
      providerId: old.providerId,
      ratings: old.ratings,
      comment: old.comment,
      reply: body,
      createdAt: old.createdAt,
    );
  }
}
