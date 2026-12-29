import 'dart:io';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data_failure.dart';

/// Runs [request] and turns every error into a [DataFailure].
Future<T> guardRequest<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on DataFailure {
    rethrow;
  } catch (error, stackTrace) {
    Error.throwWithStackTrace(_failureFor(error), stackTrace);
  }
}

/// The signed-in user's id. Queries for own rows must filter by it, because
/// admins can read the rows of every provider.
String requireUserId(SupabaseClient client) =>
    client.auth.currentUser?.id ?? (throw const DataFailure(_signedOut));

const _signedOut = 'NOT_AUTHENTICATED';

/// The SQLSTATE of `raise exception 'CODE'`.
const _raisedException = 'P0001';

final _contractCode = RegExp(r'^[A-Z]+(_[A-Z]+)*$');

DataFailure _failureFor(Object error) => switch (error) {
  ClientException() || IOException() => const DataFailure.noConnection(),
  // The SDK renews an expired session before the request, so these come from
  // the renewal. Without a status there was no response.
  AuthRetryableFetchException(statusCode: null) =>
    const DataFailure.noConnection(),
  AuthRetryableFetchException() => const DataFailure(),
  AuthException() => const DataFailure(_signedOut),
  PostgrestException(code: _raisedException, :final message)
      when _contractCode.hasMatch(message) =>
    DataFailure(message),
  _ => const DataFailure(),
};
