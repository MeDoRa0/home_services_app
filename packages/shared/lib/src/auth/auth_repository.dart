import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(Supabase.instance.client.auth),
);

/// Phone login. Phones are in E.164 form. [sendCode] and [verifyCode] throw
/// only [AuthFailure].
abstract interface class AuthRepository {
  bool get isSignedIn;

  /// Emits [isSignedIn] when it changes.
  Stream<bool> get signedInChanges;

  Future<void> sendCode(String phone);

  Future<void> verifyCode({required String phone, required String code});

  Future<void> signOut();
}

enum AuthFailureReason {
  /// The code is wrong or has expired. The server does not say which.
  invalidCode,
  cannotReceiveCode,
  tooManyAttempts,
  noConnection,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure(this.reason);

  final AuthFailureReason reason;

  @override
  String toString() => 'AuthFailure(${reason.name})';
}

class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._auth);

  final GoTrueClient _auth;

  @override
  bool get isSignedIn => _auth.currentSession != null;

  // The SDK reports a failed token refresh as a stream error. The user is
  // still signed in then, so it is not a change.
  @override
  Stream<bool> get signedInChanges => _auth.onAuthStateChange
      .handleError((_) {})
      .map((_) => isSignedIn)
      .distinct();

  @override
  Future<void> sendCode(String phone) =>
      _guard(() => _auth.signInWithOtp(phone: phone));

  @override
  Future<void> verifyCode({required String phone, required String code}) =>
      _guard(
        () => _auth.verifyOTP(phone: phone, token: code, type: OtpType.sms),
      );

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on AuthException {
      // The SDK removes the local session before it calls the server, so the
      // user is signed out here even when that call fails.
    }
  }

  Future<void> _guard(Future<void> Function() request) async {
    try {
      await request();
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(AuthFailure(_reasonFor(error)), stackTrace);
    }
  }
}

AuthFailureReason _reasonFor(Object error) => switch (error) {
  // Without a status there was no response. Server errors (5xx) have one.
  AuthRetryableFetchException(statusCode: null) =>
    AuthFailureReason.noConnection,
  AuthException(statusCode: '429') => AuthFailureReason.tooManyAttempts,
  AuthException(:final code) => switch (code) {
    'otp_expired' => AuthFailureReason.invalidCode,
    'sms_send_failed' ||
    'phone_provider_disabled' ||
    'otp_disabled' ||
    'signup_disabled' => AuthFailureReason.cannotReceiveCode,
    'over_sms_send_rate_limit' ||
    'over_request_rate_limit' => AuthFailureReason.tooManyAttempts,
    _ => AuthFailureReason.unknown,
  },
  _ => AuthFailureReason.unknown,
};
