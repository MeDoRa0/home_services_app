import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:shared/shared.dart';

import 'helpers/mock_supabase.dart';

Matcher _fails({String? code, bool isNoConnection = false}) => throwsA(
  isA<DataFailure>()
      .having((failure) => failure.code, 'code', code)
      .having((failure) => failure.isNoConnection, 'offline', isNoConnection),
);

/// Runs [body] without the waits between the SDK's attempts.
Future<void> _withoutWaiting(Future<void> Function() body) => runZoned(
  body,
  zoneSpecification: ZoneSpecification(
    createTimer: (_, parent, zone, _, callback) =>
        parent.createTimer(zone, Duration.zero, callback),
  ),
);

void main() {
  Future<Object?> completeProfile(Response Function(Request) answer) async {
    final supabase = await signedIn(answer);
    return SupabaseProfileRepository(supabase.client).completeProfile('منى');
  }

  test('a code raised by the database is kept', () {
    expect(
      completeProfile((_) => raised('INVALID_INPUT')),
      _fails(code: 'INVALID_INPUT'),
    );
  });

  final unknownErrors = {
    'a constraint': json({
      'code': '23514',
      'message': 'new row violates check constraint "x"',
    }, status: 400),
    // Its message looks like a code, but it is not from `raise exception`.
    'another SQLSTATE': json({
      'code': '42501',
      'message': 'FORBIDDEN',
    }, status: 403),
    'a raised sentence': raised('Something technical'),
    'a gateway page': Response('<html>Bad gateway</html>', 502),
    'an unreadable success': Response('<html>Hello</html>', 200),
    'an unexpected shape': json({'id': 1}),
  };
  unknownErrors.forEach((name, response) {
    test('$name has no code', () {
      expect(completeProfile((_) => response), _fails());
    });
  });

  for (final error in [
    const SocketException('Failed host lookup'),
    ClientException('Connection closed'),
    const HandshakeException(),
  ]) {
    test('${error.runtimeType} is no connection', () {
      expect(completeProfile((_) => throw error), _fails(isNoConnection: true));
    });
  }

  test('a Storage error has no code', () async {
    final supabase = await signedIn(
      (_) => json({
        'statusCode': '403',
        'error': 'Unauthorized',
        'message': 'new row violates row-level security policy',
      }, status: 400),
    );
    final repository = SupabaseProviderAccountRepository(supabase.client);

    await expectLater(repository.addPortfolioImage(jpeg), _fails());
    expect(supabase.requests, hasLength(1));
  });

  test('own data without a session is NOT_AUTHENTICATED', () {
    final supabase = MockSupabase((_) => json(<Object>[]));
    addTearDown(supabase.client.dispose);

    expect(
      SupabaseProfileRepository(supabase.client).getOwnProfile(),
      _fails(code: 'NOT_AUTHENTICATED'),
    );
  });

  group('when the expired session cannot be renewed', () {
    Future<void> request(Response Function(Request) renewal) async {
      final supabase = MockSupabase(renewal);
      addTearDown(supabase.client.dispose);
      // The SDK only accepts a session that is still valid, so it expires here.
      await supabase.signIn();
      supabase.client.auth.currentSession!.expiresAt = 1000000000;
      await _withoutWaiting(
        SupabaseProfileRepository(supabase.client).getOwnProfile,
      );
    }

    test('it is no connection if the server was not reached', () {
      expect(
        request((_) => throw const SocketException('Failed host lookup')),
        _fails(isNoConnection: true),
      );
    });

    test('it is NOT_AUTHENTICATED if the server refused', () {
      expect(
        request((_) => json({'code': 'refresh_token_not_found'}, status: 400)),
        _fails(code: 'NOT_AUTHENTICATED'),
      );
    });
  });

  test('failureMessage picks the text for each kind of failure', () {
    for (final locale in SharedLocalizations.supportedLocales) {
      final l10n = lookupSharedLocalizations(locale);
      final messages = {
        const DataFailure('LIMIT_REACHED'): l10n.errorLimitReached,
        const DataFailure(): l10n.errorGeneric,
        const DataFailure.noConnection(): l10n.errorNoConnection,
        StateError('Technical details'): l10n.errorGeneric,
      };
      messages.forEach((error, message) {
        expect(failureMessage(l10n, error), message);
      });
    }
  });
}
