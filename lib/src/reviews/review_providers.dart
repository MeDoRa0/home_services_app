import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

/// Newest first.
final providerReviewsProvider = FutureProvider.autoDispose
    .family<List<Review>, String>(
      (ref, providerId) =>
          ref.watch(reviewRepositoryProvider).getForProvider(providerId),
      retry: (_, _) => null,
    );

/// Null until the customer reviews the booking.
final bookingReviewProvider = FutureProvider.autoDispose
    .family<Review?, String>(
      (ref, bookingId) =>
          ref.watch(reviewRepositoryProvider).getForBooking(bookingId),
      retry: (_, _) => null,
    );
