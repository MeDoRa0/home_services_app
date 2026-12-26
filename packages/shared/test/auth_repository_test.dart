import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:shared/shared.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _phone = '+201012345678';

SupabaseAuthRepository _repository(MockClientHandler handler) =>
    SupabaseAuthRepository(
      GoTrueClient(
        url: 'https://example.supabase.co/auth/v1',
        httpClient: MockClient(handler),
        autoRefreshToken: false,
      ),
    );

/// An error response in the format of the Auth server.
Response _error(int status, String code) => Response(
  jsonEncode({'code': code, 'message': 'Technical details'}),
  status,
  headers: {'x-supabase-api-version': '2024-01-01'},
);

Response _session() => Response(
  jsonEncode({
    'access_token': 'access',
    'refresh_token': 'refresh',
    'token_type': 'bearer',
    'expires_in': 3600,
    'user': {
      'id': 'user-1',
      'aud': 'authenticated',
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'created_at': '2026-01-01T00:00:00Z',
    },
  }),
  200,
);

Matcher _failsWith(AuthFailureReason reason) => throwsA(
  isA<AuthFailure>().having((failure) => failure.reason, 'reason', reason),
);

void main() {
  final sendCodeErrors = {
    // A number that is not a test number of the demo project.
    _error(422, 'sms_send_failed'): AuthFailureReason.cannotReceiveCode,
    _error(400, 'phone_provider_disabled'): AuthFailureReason.cannotReceiveCode,
    _error(429, 'over_sms_send_rate_limit'): AuthFailureReason.tooManyAttempts,
    _error(500, 'unexpected_failure'): AuthFailureReason.unknown,
    _error(400, 'something_new'): AuthFailureReason.unknown,
    Response('', 400): AuthFailureReason.unknown,
  };
  sendCodeErrors.forEach((response, reason) {
    test('sendCode: ${response.statusCode} ${response.body} is $reason', () {
      final repository = _repository((_) async => response);

      expect(repository.sendCode(_phone), _failsWith(reason));
    });
  });

  test('a network failure is noConnection', () {
    final repository = _repository(
      (_) async => throw const SocketException('Failed host lookup'),
    );

    expect(
      repository.sendCode(_phone),
      _failsWith(AuthFailureReason.noConnection),
    );
  });

  test('a wrong or expired code is invalidCode', () async {
    final repository = _repository((_) async => _error(403, 'otp_expired'));

    await expectLater(
      repository.verifyCode(phone: _phone, code: '000000'),
      _failsWith(AuthFailureReason.invalidCode),
    );
    expect(repository.isSignedIn, isFalse);
  });

  test('signs in, and signs out even without a connection', () async {
    final repository = _repository((request) async {
      if (request.url.path.endsWith('/logout')) {
        throw const SocketException('Failed host lookup');
      }
      expect(request.url.path, endsWith('/verify'));
      expect(
        jsonDecode(request.body),
        allOf(
          containsPair('phone', _phone),
          containsPair('token', '123456'),
          containsPair('type', 'sms'),
        ),
      );
      return _session();
    });
    expect(repository.isSignedIn, isFalse);
    final changes = expectLater(
      repository.signedInChanges,
      emitsInOrder([true, false]),
    );

    await repository.verifyCode(phone: _phone, code: '123456');
    expect(repository.isSignedIn, isTrue);
    // Lets the stream deliver the change before the next one.
    await pumpEventQueue();

    await repository.signOut();
    expect(repository.isSignedIn, isFalse);
    await changes;
  });

  test('a stream error does not reach the app', () async {
    final auth = GoTrueClient(autoRefreshToken: false);
    final values = <bool>[];
    final subscription = SupabaseAuthRepository(auth).signedInChanges
        .listen(values.add);

    // An unreadable saved session makes the SDK emit an error.
    await expectLater(auth.recoverSession('{'), throwsFormatException);
    await pumpEventQueue();

    expect(values, isEmpty);
    await subscription.cancel();
  });
}
