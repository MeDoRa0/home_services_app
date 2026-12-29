import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../addresses/address.dart';
import '../data/jpeg_upload.dart';
import '../data/supabase_request.dart';
import '../data/table_changes.dart';
import 'service_request.dart';

final requestRepositoryProvider = Provider<RequestRepository>(
  (ref) => SupabaseRequestRepository(Supabase.instance.client),
);

/// Service requests, for their customer and for providers. Methods throw only
/// `DataFailure`.
abstract interface class RequestRepository {
  /// The signed-in customer's requests without the expired ones, newest first.
  Future<List<ServiceRequest>> getOwnRequests();

  /// Emits when [getOwnRequests] should be read again.
  Stream<void> get ownRequestChanges;

  /// Fails with `NOT_FOUND` for a provider once the request is closed.
  Future<RequestDetails> getRequest(String id);

  /// Links to the images at [paths] that work for an hour. An image that is
  /// missing is left out.
  Future<List<String>> getMediaUrls(List<String> paths);

  /// Returns the id of the new request. [images] are at most 5 JPEG files of
  /// at most 5 MB each.
  Future<String> create({
    required String categoryId,
    required String description,
    required Address address,
    required DateTime windowStart,
    required DateTime windowEnd,
    List<Uint8List> images = const [],
  });

  /// Only while the request is open.
  Future<void> cancel(String id, CustomerCancelReason reason, {String? note});

  /// Only after the provider cancelled, until `renewalDeadline`.
  Future<void> reschedule(
    String id, {
    required DateTime windowStart,
    required DateTime windowEnd,
  });

  /// The open requests that suit the signed-in provider, newest first.
  Future<List<AvailableRequest>> getAvailableRequests();
}

class SupabaseRequestRepository implements RequestRepository {
  const SupabaseRequestRepository(this._client);

  static const _bucket = 'request-media';

  final SupabaseClient _client;

  @override
  Future<List<ServiceRequest>> getOwnRequests() => guardRequest(() async {
    final rows = await _client
        .from('service_requests')
        .select(
          'id, customer_id, category_id, description, area_id, window_start, '
          'window_end, status, renewal_deadline, created_at',
        )
        // A provider also reads the requests of others.
        .eq('customer_id', requireUserId(_client))
        .neq('status', RequestStatus.expired.name)
        .order('created_at')
        .order('id');
    return rows.map(ServiceRequest.fromJson).toList();
  });

  @override
  Stream<void> get ownRequestChanges => tableChanges(
    _client,
    table: 'service_requests',
    column: 'customer_id',
    value: requireUserId(_client),
  );

  @override
  Future<RequestDetails> getRequest(String id) => guardRequest(
    () async => RequestDetails.fromJson(
      await _client.rpc<Map<String, dynamic>>(
        'get_request',
        params: {'p_request_id': id},
      ),
    ),
  );

  @override
  Future<List<String>> getMediaUrls(List<String> paths) =>
      guardRequest(() async {
        if (paths.isEmpty) return const [];
        final results = await _client.storage
            .from(_bucket)
            .createSignedUrlsResult(paths, 60 * 60);
        return [
          for (final result in results)
            if (result is SignedUrlSuccess) result.signedUrl,
        ];
      });

  @override
  Future<String> create({
    required String categoryId,
    required String description,
    required Address address,
    required DateTime windowStart,
    required DateTime windowEnd,
    List<Uint8List> images = const [],
  }) => guardRequest(() async {
    // All are checked first, so a bad one does not leave the others uploaded.
    images.forEach(requireValidJpeg);
    final paths = await Future.wait([
      for (final bytes in images)
        uploadJpeg(_client, bucket: _bucket, bytes: bytes),
    ]);
    return _client.rpc<String>(
      'create_request',
      params: {
        'p_category_id': categoryId,
        'p_description': description,
        'p_address': address.toJson(),
        'p_window_start': _iso(windowStart),
        'p_window_end': _iso(windowEnd),
        'p_media_paths': paths,
      },
    );
  });

  @override
  Future<void> cancel(String id, CustomerCancelReason reason, {String? note}) =>
      guardRequest(
        () => _client.rpc<void>(
          'cancel_request',
          params: {'p_request_id': id, 'p_reason': reason.code, 'p_note': note},
        ),
      );

  @override
  Future<void> reschedule(
    String id, {
    required DateTime windowStart,
    required DateTime windowEnd,
  }) => guardRequest(
    () => _client.rpc<void>(
      'reschedule_request',
      params: {
        'p_request_id': id,
        'p_window_start': _iso(windowStart),
        'p_window_end': _iso(windowEnd),
      },
    ),
  );

  @override
  Future<List<AvailableRequest>> getAvailableRequests() =>
      guardRequest(() async {
        final rows = await _client.rpc<List<Map<String, dynamic>>>(
          'list_available_requests',
        );
        return rows.map(AvailableRequest.fromJson).toList();
      });
}

String _iso(DateTime time) => time.toUtc().toIso8601String();
