import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_request.dart';
import '../data/table_changes.dart';
import 'offer.dart';
import 'terms.dart';

final offerRepositoryProvider = Provider<OfferRepository>(
  (ref) => SupabaseOfferRepository(Supabase.instance.client),
);

/// Offers, for the customer who gets them and the provider who makes them.
/// Methods throw only `DataFailure`.
abstract interface class OfferRepository {
  /// The offers that the customer of a request can still use, oldest first.
  Future<List<ReceivedOffer>> getReceivedOffers(String requestId);

  /// Emits when [getReceivedOffers] should be read again.
  Stream<void> receivedOfferChanges(String requestId);

  /// Every offer of the signed-in provider, newest first.
  Future<List<OwnOffer>> getOwnOffers();

  /// Emits when [getOwnOffers] should be read again.
  Stream<void> get ownOfferChanges;

  /// Returns the id of the new offer.
  Future<String> submit(
    String requestId,
    Terms terms, {
    required int cancellationFeePiasters,
  });

  /// Only an active offer that is not being negotiated.
  Future<void> withdraw(String offerId);
}

class SupabaseOfferRepository implements OfferRepository {
  const SupabaseOfferRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<ReceivedOffer>> getReceivedOffers(String requestId) =>
      guardRequest(() async {
        final rows = await _client.rpc<List<Map<String, dynamic>>>(
          'list_offers',
          params: {'p_request_id': requestId},
        );
        return rows.map(ReceivedOffer.fromJson).toList();
      });

  @override
  Stream<void> receivedOfferChanges(String requestId) => tableChanges(
    _client,
    table: 'offers',
    column: 'request_id',
    value: requestId,
  );

  @override
  Future<List<OwnOffer>> getOwnOffers() => guardRequest(() async {
    final rows = await _client
        .from('offers')
        .select(
          'id, request_id, category_id, area_id, price_piasters, arrival_at, '
          'deposit_piasters, cancellation_fee_piasters, status, created_at',
        )
        // A customer also reads the offers of others.
        .eq('provider_id', requireUserId(_client))
        .order('created_at')
        .order('id');
    return rows.map(OwnOffer.fromJson).toList();
  });

  @override
  Stream<void> get ownOfferChanges => tableChanges(
    _client,
    table: 'offers',
    column: 'provider_id',
    value: requireUserId(_client),
  );

  @override
  Future<String> submit(
    String requestId,
    Terms terms, {
    required int cancellationFeePiasters,
  }) => guardRequest(
    () => _client.rpc<String>(
      'submit_offer',
      params: {
        'p_request_id': requestId,
        ...terms.toParams(),
        'p_cancellation_fee_piasters': cancellationFeePiasters,
      },
    ),
  );

  @override
  Future<void> withdraw(String offerId) => guardRequest(
    () => _client.rpc<void>('withdraw_offer', params: {'p_offer_id': offerId}),
  );
}
