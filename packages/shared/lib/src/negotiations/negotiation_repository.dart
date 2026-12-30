import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/data_failure.dart';
import '../data/supabase_request.dart';
import '../data/table_changes.dart';
import '../offers/terms.dart';
import 'negotiation.dart';

final negotiationRepositoryProvider = Provider<NegotiationRepository>(
  (ref) => SupabaseNegotiationRepository(Supabase.instance.client),
);

/// Negotiations of the signed-in user. Methods throw only `DataFailure`.
abstract interface class NegotiationRepository {
  Future<Negotiation> getNegotiation(String id);

  /// Emits when [getNegotiation] should be read again, also for a proposal.
  Stream<void> negotiationChanges(String id);

  /// The open negotiation of the customer's request. A request has at most one.
  Future<Negotiation?> getOpenForRequest(String requestId);

  /// Emits when [getOpenForRequest] should be read again.
  Stream<void> requestNegotiationChanges(String requestId);

  /// The open negotiations of the signed-in provider, newest first.
  Future<List<Negotiation>> getOpenAsProvider();

  /// Emits when [getOpenAsProvider] should be read again.
  Stream<void> get providerNegotiationChanges;

  /// Returns the id of the negotiation, which starts with the terms of the
  /// offer as version 1.
  Future<String> start(String offerId);

  /// Returns the new version. An agreed negotiation becomes active again.
  Future<int> propose(String id, Terms terms);

  /// Fails with `TERMS_CHANGED` when [version] is not the latest.
  Future<void> accept(String id, int version);

  /// The offer stays available to the customer.
  Future<void> end(String id);
}

class SupabaseNegotiationRepository implements NegotiationRepository {
  const SupabaseNegotiationRepository(this._client);

  static const _columns =
      'id, request_id, offer_id, provider_id, customer_name, provider_name, '
      'status, offers(cancellation_fee_piasters), '
      'proposals(version, author_id, price_piasters, arrival_at, '
      'deposit_piasters, created_at)';

  final SupabaseClient _client;

  Negotiation _parse(Map<String, dynamic> row) =>
      Negotiation.fromJson(row, userId: requireUserId(_client));

  PostgrestFilterBuilder<List<Map<String, dynamic>>> get _open =>
      _client.from('negotiations').select(_columns).inFilter('status', [
        NegotiationStatus.active.name,
        NegotiationStatus.agreed.name,
      ]);

  /// A proposal also updates its negotiation, so one table is enough.
  Stream<void> _changes(String column, String value) => tableChanges(
    _client,
    table: 'negotiations',
    column: column,
    value: value,
  );

  @override
  Future<Negotiation> getNegotiation(String id) => guardRequest(() async {
    final row = await _client
        .from('negotiations')
        .select(_columns)
        .eq('id', id)
        .maybeSingle();
    return row == null ? throw const DataFailure('NOT_FOUND') : _parse(row);
  });

  @override
  Stream<void> negotiationChanges(String id) => _changes('id', id);

  @override
  Future<Negotiation?> getOpenForRequest(String requestId) =>
      guardRequest(() async {
        final row = await _open.eq('request_id', requestId).maybeSingle();
        return row == null ? null : _parse(row);
      });

  @override
  Stream<void> requestNegotiationChanges(String requestId) =>
      _changes('request_id', requestId);

  @override
  Future<List<Negotiation>> getOpenAsProvider() => guardRequest(() async {
    final rows = await _open
        // The same account can also be a customer.
        .eq('provider_id', requireUserId(_client))
        .order('created_at')
        .order('id');
    return rows.map(_parse).toList();
  });

  @override
  Stream<void> get providerNegotiationChanges =>
      _changes('provider_id', requireUserId(_client));

  @override
  Future<String> start(String offerId) => guardRequest(
    () => _client.rpc<String>(
      'start_negotiation',
      params: {'p_offer_id': offerId},
    ),
  );

  @override
  Future<int> propose(String id, Terms terms) => guardRequest(
    () => _client.rpc<int>(
      'propose',
      params: {'p_negotiation_id': id, ...terms.toParams()},
    ),
  );

  @override
  Future<void> accept(String id, int version) => guardRequest(
    () => _client.rpc<void>(
      'accept_proposal',
      params: {'p_negotiation_id': id, 'p_version': version},
    ),
  );

  @override
  Future<void> end(String id) => guardRequest(
    () =>
        _client.rpc<void>('end_negotiation', params: {'p_negotiation_id': id}),
  );
}
