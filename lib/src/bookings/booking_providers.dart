import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

import '../requests/arrival_window_field.dart';
import '../requests/request_providers.dart';

final _bookingChangesProvider = NotifierProvider.autoDispose
    .family<ChangeCounter, int, String>(
      (id) => ChangeCounter(
        (ref) => ref.watch(bookingRepositoryProvider).bookingChanges(id),
      ),
    );

/// The old booking stays while it is read again.
final bookingProvider = FutureProvider.autoDispose.family<Booking, String>((
  ref,
  id,
) {
  ref.watch(_bookingChangesProvider(id));
  return ref.watch(bookingRepositoryProvider).getBooking(id);
}, retry: (_, _) => null);

/// The id of the last booking of a request, or null before the first. Only
/// the status of the request tells about another booking.
final requestBookingIdProvider = FutureProvider.autoDispose
    .family<String?, String>((ref, requestId) async {
      final repository = ref.watch(bookingRepositoryProvider);
      await ref.watch(
        requestDetailsProvider(requestId)
            .selectAsync((details) => details.request.status),
      );
      return (await repository.getLatestForRequest(requestId))?.id;
    }, retry: (_, _) => null);

final bookingRulesProvider = FutureProvider.autoDispose<BookingRules>(
  (ref) => ref.watch(bookingRepositoryProvider).getRules(),
  retry: (_, _) => null,
);

/// Time for the provider to finish typing or scanning the last code.
const _renewBeforeEnd = Duration(seconds: 15);

typedef ShownArrivalCode = ({String code, DateTime renewsAt});

/// The code to show to the provider. A new one replaces it shortly before it
/// expires.
final arrivalCodeProvider = FutureProvider.autoDispose
    .family<ShownArrivalCode, String>((ref, bookingId) async {
      final repository = ref.watch(bookingRepositoryProvider);
      final clock = ref.watch(clockProvider);
      final rules = await ref.watch(bookingRulesProvider.future);
      final renewAfter = rules.arrivalCodeLifetime - _renewBeforeEnd;
      // Before the request, so a slow answer does not make the code look newer.
      final renewsAt = clock().add(renewAfter);
      final arrivalCode = await repository.issueArrivalCode(bookingId);
      if (ref.mounted) {
        final timer = Timer(renewsAt.difference(clock()), ref.invalidateSelf);
        ref.onDispose(timer.cancel);
      }
      return (code: arrivalCode.code, renewsAt: renewsAt);
    }, retry: (_, _) => null);

/// Reads everything that a step in [booking] can change, without waiting for
/// the server to report it.
void refreshAfterBookingStep(WidgetRef ref, Booking booking) => ref
  ..invalidate(bookingProvider(booking.id))
  ..invalidate(requestDetailsProvider(booking.requestId))
  ..invalidate(ownRequestsProvider);
