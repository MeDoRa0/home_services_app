import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/data_failure.dart';
import '../data/supabase_request.dart';
import 'address.dart';

final addressRepositoryProvider = Provider<AddressRepository>(
  (ref) => SupabaseAddressRepository(Supabase.instance.client),
);

/// The signed-in user's saved addresses. Methods throw only [DataFailure].
abstract interface class AddressRepository {
  /// The default one first, then the oldest first.
  Future<List<SavedAddress>> getAddresses();

  /// The first address becomes the default.
  Future<SavedAddress> add({required String label, required Address address});

  Future<SavedAddress> update(
    String id, {
    required String label,
    required Address address,
  });

  /// Deleting the default address leaves the user without one.
  Future<void> delete(String id);

  Future<void> setDefault(String id);
}

class SupabaseAddressRepository implements AddressRepository {
  const SupabaseAddressRepository(this._client);

  static const _columns =
      'id, label, area_id, street, building, floor, apartment, landmark, '
      'lat, lng, is_default';

  final SupabaseClient _client;

  @override
  Future<List<SavedAddress>> getAddresses() => guardRequest(() async {
    final rows = await _client
        .from('addresses')
        .select(_columns)
        .eq('user_id', requireUserId(_client))
        .order('is_default')
        .order('created_at', ascending: true)
        .order('id', ascending: true);
    return rows.map(SavedAddress.fromJson).toList();
  });

  @override
  Future<SavedAddress> add({required String label, required Address address}) =>
      guardRequest(
        () async => SavedAddress.fromJson(
          await _client
              .from('addresses')
              .insert(_row(label, address))
              .select(_columns)
              .single(),
        ),
      );

  @override
  Future<SavedAddress> update(
    String id, {
    required String label,
    required Address address,
  }) => guardRequest(() async {
    final rows = await _client
        .from('addresses')
        .update(_row(label, address))
        .eq('id', id)
        .select(_columns);
    if (rows.isEmpty) throw const DataFailure('NOT_FOUND');
    return SavedAddress.fromJson(rows.single);
  });

  Map<String, dynamic> _row(String label, Address address) => {
    'label': label.trim(),
    ...address.toJson(),
  };

  @override
  Future<void> delete(String id) =>
      guardRequest(() => _client.from('addresses').delete().eq('id', id));

  @override
  Future<void> setDefault(String id) => guardRequest(
    () =>
        _client.rpc<void>('set_default_address', params: {'p_address_id': id}),
  );
}
