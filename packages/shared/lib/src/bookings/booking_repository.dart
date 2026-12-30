import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/data_failure.dart';
import '../data/supabase_request.dart';
import '../data/table_changes.dart';
import '../requests/service_request.dart';
import 'booking.dart';

final bookingRepositoryProvider = Provider<BookingRepository>(
  (ref) => SupabaseBookingRepository(Supabase.instance.client),
);

/// Bookings, for their customer and their provider. A step that does not follow
/// the current status fails with `INVALID_TRANSITION`. Methods throw only
/// `DataFailure`.
abstract interface class BookingRepository {
  Future<Booking> getBooking(String id);

  /// Emits when [getBooking] should be read again.
  Stream<void> bookingChanges(String id);

  /// The last booking of a request, or null before the first. A request that
  /// its provider cancelled can be booked again.
  Future<Booking?> getLatestForRequest(String requestId);

  Future<BookingRules> getRules();

  /// Every booking of the signed-in provider, the latest appointment first.
  Future<List<Booking>> getOwnAsProvider();

  /// Emits when [getOwnAsProvider] should be read again.
  Stream<void> get providerBookingChanges;

  /// Books the agreed terms, and returns the id of the booking. Confirming a
  /// negotiation again returns the same one. Fails with `TERMS_CHANGED` when
  /// [version] is not the latest, and with `PROVIDER_TIME_CONFLICT` when the
  /// provider got another booking meanwhile.
  Future<String> confirm(
    String negotiationId, {
    required int version,
    required PaymentMethod paymentMethod,
  });

  /// A new code for the customer to show, which replaces the last one. Only
  /// while the provider is on the way.
  Future<ArrivalCode> issueArrivalCode(String id);

  Future<void> startTrip(String id);

  /// Fails with `CODE_INVALID`, or with `CODE_EXPIRED` when the customer has to
  /// show a new code.
  Future<void> confirmArrival(String id, String code);

  Future<void> startWork(String id);

  /// Asks the customer whether the service is done.
  Future<void> requestCompletion(String id);

  /// Takes [requestCompletion] back.
  Future<void> resumeWork(String id);

  /// The customer's answer to [requestCompletion]. Done completes the booking
  /// at once. Not done is only recorded: the booking still completes by itself.
  Future<void> answerCompletion(String id, {required bool isDone});

  /// Closes the request too. Possible until the provider asks for the
  /// completion.
  Future<void> cancelAsCustomer(
    String id,
    CustomerCancelReason reason, {
    String? note,
  });

  /// Opens the request again for other providers, or closes it when the
  /// customer is absent. Possible until the work starts. Fails with `TOO_EARLY`
  /// when the customer may still come.
  Future<void> cancelAsProvider(
    String id,
    ProviderCancelReason reason, {
    String? note,
  });
}

class SupabaseBookingRepository implements BookingRepository {
  const SupabaseBookingRepository(this._client);

  static const _columns =
      'id, request_id, negotiation_id, category_id, area_id, provider_id, '
      'customer_name, provider_name, price_piasters, appointment_at, '
      'deposit_piasters, cancellation_fee_piasters, payment_method, status, '
      'completion_requested_at, customer_said_done, cancelled_by, '
      'cancel_reason';

  final SupabaseClient _client;

  Future<void> _step(String function, String id) => guardRequest(
    () => _client.rpc<void>(function, params: {'p_booking_id': id}),
  );

  Future<void> _cancel(String id, String reason, String? note) => guardRequest(
    () => _client.rpc<void>(
      'cancel_booking',
      params: {'p_booking_id': id, 'p_reason': reason, 'p_note': note},
    ),
  );

  @override
  Future<Booking> getBooking(String id) => guardRequest(() async {
    final row = await _client
        .from('bookings')
        .select(_columns)
        .eq('id', id)
        .maybeSingle();
    return row == null
        ? throw const DataFailure('NOT_FOUND')
        : Booking.fromJson(row);
  });

  @override
  Stream<void> bookingChanges(String id) =>
      tableChanges(_client, table: 'bookings', column: 'id', value: id);

  @override
  Future<Booking?> getLatestForRequest(String requestId) =>
      guardRequest(() async {
        final row = await _client
            .from('bookings')
            .select(_columns)
            .eq('request_id', requestId)
            .order('created_at')
            .limit(1)
            .maybeSingle();
        return row == null ? null : Booking.fromJson(row);
      });

  @override
  Future<BookingRules> getRules() => guardRequest(() async {
    const timeout = 'completion_timeout_minutes';
    const absentWait = 'absent_wait_minutes';
    const codeLifetime = 'arrival_code_ttl_seconds';
    final rows = await _client.from('settings').select('key, value').inFilter(
      'key',
      [timeout, absentWait, codeLifetime],
    );
    final values = {
      for (final row in rows) row['key'] as String: row['value'] as int,
    };
    return BookingRules(
      completionTimeout: Duration(minutes: values[timeout]!),
      absentWait: Duration(minutes: values[absentWait]!),
      arrivalCodeLifetime: Duration(seconds: values[codeLifetime]!),
    );
  });

  @override
  Future<List<Booking>> getOwnAsProvider() => guardRequest(() async {
    final rows = await _client
        .from('bookings')
        .select(_columns)
        // The same account can also be a customer.
        .eq('provider_id', requireUserId(_client))
        .order('appointment_at')
        .order('id');
    return rows.map(Booking.fromJson).toList();
  });

  @override
  Stream<void> get providerBookingChanges => tableChanges(
    _client,
    table: 'bookings',
    column: 'provider_id',
    value: requireUserId(_client),
  );

  @override
  Future<String> confirm(
    String negotiationId, {
    required int version,
    required PaymentMethod paymentMethod,
  }) => guardRequest(
    () => _client.rpc<String>(
      'confirm_booking',
      params: {
        'p_negotiation_id': negotiationId,
        'p_version': version,
        'p_payment_method': paymentMethod.name,
      },
    ),
  );

  @override
  Future<ArrivalCode> issueArrivalCode(String id) => guardRequest(
    () async => ArrivalCode.fromJson(
      await _client.rpc<Map<String, dynamic>>(
        'issue_arrival_code',
        params: {'p_booking_id': id},
      ),
    ),
  );

  @override
  Future<void> startTrip(String id) => _step('start_trip', id);

  @override
  Future<void> confirmArrival(String id, String code) => guardRequest(() async {
    // The server counts wrong codes, so it returns the error and does not
    // raise it.
    final result = await _client.rpc<Map<String, dynamic>>(
      'confirm_arrival',
      params: {'p_booking_id': id, 'p_code': code},
    );
    if (result['ok'] != true) throw DataFailure(result['error'] as String?);
  });

  @override
  Future<void> startWork(String id) => _step('start_work', id);

  @override
  Future<void> requestCompletion(String id) => _step('request_completion', id);

  @override
  Future<void> resumeWork(String id) => _step('resume_work', id);

  @override
  Future<void> answerCompletion(String id, {required bool isDone}) =>
      guardRequest(
        () => _client.rpc<void>(
          'respond_completion',
          params: {'p_booking_id': id, 'p_done': isDone},
        ),
      );

  @override
  Future<void> cancelAsCustomer(
    String id,
    CustomerCancelReason reason, {
    String? note,
  }) => _cancel(id, reason.code, note);

  @override
  Future<void> cancelAsProvider(
    String id,
    ProviderCancelReason reason, {
    String? note,
  }) => _cancel(id, reason.code, note);
}
