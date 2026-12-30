import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

import '../requests/request_providers.dart';

/// What the customer chooses from on an open request: the offers, oldest
/// first, and the open negotiation. While there is one, no other offer can be
/// accepted or negotiated.
typedef OfferBoard = ({List<ReceivedOffer> offers, Negotiation? negotiation});

final _offerChangesProvider = NotifierProvider.autoDispose
    .family<ChangeCounter, int, String>(
      (requestId) => ChangeCounter(
        (ref) =>
            ref.watch(offerRepositoryProvider).receivedOfferChanges(requestId),
      ),
    );

final _requestNegotiationChangesProvider = NotifierProvider.autoDispose
    .family<ChangeCounter, int, String>(
      (requestId) => ChangeCounter(
        (ref) => ref
            .watch(negotiationRepositoryProvider)
            .requestNegotiationChanges(requestId),
      ),
    );

/// The offers on a request. The old ones stay while they are read again.
final offerBoardProvider = FutureProvider.autoDispose
    .family<OfferBoard, String>((ref, requestId) async {
      ref
        ..watch(_offerChangesProvider(requestId))
        ..watch(_requestNegotiationChangesProvider(requestId));
      final offers = ref
          .watch(offerRepositoryProvider)
          .getReceivedOffers(requestId);
      final negotiation = ref
          .watch(negotiationRepositoryProvider)
          .getOpenForRequest(requestId);
      // Fails with the first error itself, which has a message for the
      // customer.
      await Future.wait([offers, negotiation]);
      return (offers: await offers, negotiation: await negotiation);
    }, retry: (_, _) => null);

final _negotiationChangesProvider = NotifierProvider.autoDispose
    .family<ChangeCounter, int, String>(
      (id) => ChangeCounter(
        (ref) =>
            ref.watch(negotiationRepositoryProvider).negotiationChanges(id),
      ),
    );

final negotiationProvider = FutureProvider.autoDispose
    .family<Negotiation, String>((ref, id) {
      ref.watch(_negotiationChangesProvider(id));
      return ref.watch(negotiationRepositoryProvider).getNegotiation(id);
    }, retry: (_, _) => null);

/// Reads everything that a step in [negotiation] can change, without waiting
/// for the server to report it.
void refreshAfterStep(WidgetRef ref, Negotiation negotiation) => ref
  ..invalidate(negotiationProvider(negotiation.id))
  ..invalidate(offerBoardProvider(negotiation.requestId))
  ..invalidate(requestDetailsProvider(negotiation.requestId))
  ..invalidate(ownRequestsProvider);
